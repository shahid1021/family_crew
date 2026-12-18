import io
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

    serializer = ProfileSerializer(data=request.data)
    serializer.is_valid(raise_exception=True)
    serializer.save()
    return Response(serializer.data, status=status.HTTP_201_CREATED)


@api_view(["GET"])
def get_profile(request, profile_id):
    profile = get_object_or_404(Profile, id=profile_id)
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
        members = FamilyMember.objects.filter(owner_id=owner_id)
        return Response(FamilyMemberSerializer(members, many=True).data)

    owner_id = request.data.get("owner_id")
    owner = get_object_or_404(Profile, id=owner_id)
    member_id = request.data.get("id")
    existing = FamilyMember.objects.filter(id=member_id, owner=owner).first()

    if existing:
        serializer = FamilyMemberSerializer(existing, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save(owner=owner)
        return Response(serializer.data)

    serializer = FamilyMemberSerializer(data=request.data)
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
        events = EventItem.objects.filter(owner_id=owner_id)
        return Response(EventItemSerializer(events, many=True).data)

    owner_id = request.data.get("owner_id")
    owner = get_object_or_404(Profile, id=owner_id)
    event_id = request.data.get("id")
    existing = EventItem.objects.filter(id=event_id, owner=owner).first()

    if existing:
        serializer = EventItemSerializer(existing, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save(owner=owner)
        return Response(serializer.data)

    serializer = EventItemSerializer(data=request.data)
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
        photos = PhotoItem.objects.filter(owner_id=owner_id)
        return Response(
            PhotoItemSerializer(photos, many=True, context={"request": request}).data
        )

    owner_id = request.data.get("owner_id")
    owner = get_object_or_404(Profile, id=owner_id)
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
