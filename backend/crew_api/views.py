import io
import secrets
from pathlib import Path

from django.core.files.base import ContentFile
from django.shortcuts import get_object_or_404
from PIL import Image, ImageOps
from rest_framework import status
from rest_framework.decorators import api_view, parser_classes
from rest_framework.parsers import FormParser, JSONParser, MultiPartParser
from rest_framework.response import Response

from .models import EventItem, FamilyMember, PhotoItem, Profile
from .serializers import (
    EventItemSerializer,
    FamilyMemberSerializer,
    PhotoItemSerializer,
    ProfileSerializer,
)


@api_view(["GET"])
def health_check(request):
    return Response({"status": "ok", "database": "postgresql"})


def _generate_family_code():
    for _ in range(10):
        code = f"CREW-{1000 + secrets.randbelow(9000)}"
        if not Profile.objects.filter(family_code=code).exists():
            return code
    return f"CREW-{secrets.token_hex(3).upper()}"


def _resolve_crew_owner(owner_id):
    profile = get_object_or_404(Profile, id=owner_id)
    return profile.crew_owner if profile.crew_owner_id else profile


@api_view(["POST"])
def create_or_update_profile(request):
    profile_id = request.data.get("id")
    if profile_id:
        existing = Profile.objects.filter(id=profile_id).first()
        if existing:
            serializer = ProfileSerializer(existing, data=request.data, partial=True)
            serializer.is_valid(raise_exception=True)
            serializer.save()
            return Response(serializer.data)

    full_name = str(request.data.get("full_name", "")).strip()
    dob = request.data.get("date_of_birth")
    family_code = str(request.data.get("family_code", "")).strip().upper()

    if not full_name or not dob:
        return Response(
            {"detail": "Full name and date of birth are required."},
            status=status.HTTP_400_BAD_REQUEST,
        )

    if family_code:
        crew_owner = Profile.objects.filter(
            family_code__iexact=family_code, crew_owner__isnull=True
        ).first()
        if crew_owner is None:
            return Response(
                {"detail": "Family Code not found. Ask your Admin for the correct code."},
                status=status.HTTP_404_NOT_FOUND,
            )

        is_admin_self = (
            crew_owner.full_name.strip().lower() == full_name.lower()
            and str(crew_owner.date_of_birth) == str(dob)
        )
        if is_admin_self:
            return Response(ProfileSerializer(crew_owner).data)

        matched_member = FamilyMember.objects.filter(
            owner=crew_owner,
            full_name__iexact=full_name,
            date_of_birth=dob,
        ).first()
        if matched_member is None:
            return Response(
                {
                    "detail": (
                        "You are not on this family's member list yet. "
                        "Ask your Admin to add your Name and Date of Birth first."
                    )
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        existing_joined = Profile.objects.filter(
            crew_owner=crew_owner,
            full_name__iexact=full_name,
            date_of_birth=dob,
        ).first()
        if existing_joined:
            return Response(ProfileSerializer(existing_joined).data)

        joined = Profile.objects.create(
            full_name=matched_member.full_name,
            date_of_birth=matched_member.date_of_birth,
            role="Member",
            family_code=crew_owner.family_code,
            crew_owner=crew_owner,
            avatar_url=matched_member.avatar_url,
        )
        return Response(ProfileSerializer(joined).data, status=status.HTTP_201_CREATED)

    # No Family Code provided: auto-match if an Admin already added this Name + DOB.
    matching_members = list(
        FamilyMember.objects.select_related("owner").filter(
            full_name__iexact=full_name,
            date_of_birth=dob,
        )
    )
    distinct_owners = {m.owner_id: m.owner for m in matching_members}
    if len(distinct_owners) > 1:
        return Response(
            {
                "detail": (
                    "Multiple families match that Name and DOB. "
                    "Please enter your Family Code."
                )
            },
            status=status.HTTP_400_BAD_REQUEST,
        )
    if len(distinct_owners) == 1:
        matched_member = matching_members[0]
        crew_owner = matched_member.owner
        if not crew_owner.family_code:
            crew_owner.family_code = _generate_family_code()
            crew_owner.save(update_fields=["family_code"])

        existing_joined = Profile.objects.filter(
            crew_owner=crew_owner,
            full_name__iexact=full_name,
            date_of_birth=dob,
        ).first()
        if existing_joined:
            return Response(ProfileSerializer(existing_joined).data)

        joined = Profile.objects.create(
            full_name=matched_member.full_name,
            date_of_birth=matched_member.date_of_birth,
            role="Member",
            family_code=crew_owner.family_code,
            crew_owner=crew_owner,
            avatar_url=matched_member.avatar_url,
        )
        return Response(ProfileSerializer(joined).data, status=status.HTTP_201_CREATED)

    # No matching member yet -> create a new Family Crew with this user as Admin.
    data = dict(request.data)
    data["role"] = "Admin"
    data["family_code"] = _generate_family_code()
    serializer = ProfileSerializer(data=data)
    serializer.is_valid(raise_exception=True)
    serializer.save()
    return Response(serializer.data, status=status.HTTP_201_CREATED)


@api_view(["GET"])
def get_profile(request, profile_id):
    profile = get_object_or_404(Profile, id=profile_id)
    if profile.crew_owner_id is None and not profile.family_code:
        profile.family_code = _generate_family_code()
        profile.save(update_fields=["family_code"])
    return Response(ProfileSerializer(profile).data)


@api_view(["GET", "POST"])
def members_view(request):
    if request.method == "GET":
        owner_id = request.query_params.get("owner_id")
        if not owner_id:
            return Response(
                {"detail": "owner_id query parameter is required."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        owner = _resolve_crew_owner(owner_id)
        members = FamilyMember.objects.filter(owner=owner)
        return Response(FamilyMemberSerializer(members, many=True).data)

    owner_id = request.data.get("owner_id")
    owner = _resolve_crew_owner(owner_id)
    member_id = request.data.get("id")
    existing = FamilyMember.objects.filter(id=member_id, owner=owner).first()

    if existing:
        data = request.data.copy()
        data.pop("id", None)
        data.pop("owner_id", None)
        serializer = FamilyMemberSerializer(existing, data=data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save(owner=owner)
        return Response(serializer.data)

    data = request.data.copy()
    data.pop("owner_id", None)
    serializer = FamilyMemberSerializer(data=data)
    serializer.is_valid(raise_exception=True)
    serializer.save(owner=owner)
    return Response(serializer.data, status=status.HTTP_201_CREATED)


@api_view(["DELETE"])
def delete_member_view(request, member_id):
    member = get_object_or_404(FamilyMember, id=member_id)
    EventItem.objects.filter(member_id=member_id).delete()
    for photo in PhotoItem.objects.filter(member_id=member_id):
        if photo.image:
            photo.image.delete(save=False)
        photo.delete()
    member.delete()
    return Response(status=status.HTTP_204_NO_CONTENT)


@api_view(["GET", "POST"])
def events_view(request):
    if request.method == "GET":
        owner_id = request.query_params.get("owner_id")
        if not owner_id:
            return Response(
                {"detail": "owner_id query parameter is required."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        owner = _resolve_crew_owner(owner_id)
        events = EventItem.objects.filter(owner=owner)
        return Response(EventItemSerializer(events, many=True).data)

    owner_id = request.data.get("owner_id")
    owner = _resolve_crew_owner(owner_id)
    event_id = request.data.get("id")
    existing = EventItem.objects.filter(id=event_id, owner=owner).first()

    if existing:
        data = request.data.copy()
        data.pop("id", None)
        data.pop("owner_id", None)
        serializer = EventItemSerializer(existing, data=data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save(owner=owner)
        return Response(serializer.data)

    data = request.data.copy()
    data.pop("owner_id", None)
    serializer = EventItemSerializer(data=data)
    serializer.is_valid(raise_exception=True)
    serializer.save(owner=owner)
    return Response(serializer.data, status=status.HTTP_201_CREATED)


@api_view(["GET", "POST"])
@parser_classes([MultiPartParser, FormParser, JSONParser])
def photos_view(request):
    if request.method == "GET":
        owner_id = request.query_params.get("owner_id")
        if not owner_id:
            return Response(
                {"detail": "owner_id query parameter is required."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        owner = _resolve_crew_owner(owner_id)
        photos = PhotoItem.objects.filter(owner=owner)
        return Response(
            PhotoItemSerializer(photos, many=True, context={"request": request}).data
        )

    owner_id = request.data.get("owner_id")
    owner = _resolve_crew_owner(owner_id)
    member_id = request.data.get("member_id", "")
    image_file = request.FILES.get("file")
    if image_file is None:
        return Response(
            {"detail": "A multipart 'file' field is required."},
            status=status.HTTP_400_BAD_REQUEST,
        )

    compressed_file = _compress_to_webp(image_file)
    photo = PhotoItem.objects.create(
        owner=owner,
        member_id=member_id,
        image=compressed_file,
        caption=request.data.get("caption", ""),
    )
    return Response(
        PhotoItemSerializer(photo, context={"request": request}).data,
        status=status.HTTP_201_CREATED,
    )


@api_view(["DELETE"])
def delete_photo_view(request, photo_id):
    photo = get_object_or_404(PhotoItem, id=photo_id)
    if photo.image:
        photo.image.delete(save=False)
    photo.delete()
    return Response(status=status.HTTP_204_NO_CONTENT)


def _compress_to_webp(uploaded_file):
    """Resizes oversized photos and compresses to WebP to keep storage minimal."""
    try:
        uploaded_file.seek(0)
        with Image.open(uploaded_file) as img:
            img = ImageOps.exif_transpose(img)
            if img.mode not in ("RGB", "RGBA"):
                img = img.convert("RGB")
            img.thumbnail((1600, 1600), Image.Resampling.LANCZOS)
            buf = io.BytesIO()
            img.save(buf, format="WEBP", quality=82, method=4)
            stem = Path(uploaded_file.name).stem or "photo"
            return ContentFile(buf.getvalue(), name=f"{stem}.webp")
    except Exception:
        uploaded_file.seek(0)
        return uploaded_file
