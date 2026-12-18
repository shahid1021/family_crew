from rest_framework import serializers
from .models import EventItem, FamilyMember, PhotoItem, Profile


class ProfileSerializer(serializers.ModelSerializer):
    effective_owner_id = serializers.UUIDField(read_only=True)

    class Meta:
        model = Profile
        fields = [
            "id",
            "full_name",
            "date_of_birth",
            "role",
            "family_code",
            "effective_owner_id",
            "avatar_url",
        ]


class FamilyMemberSerializer(serializers.ModelSerializer):
    owner_id = serializers.UUIDField(write_only=True, required=False)

    class Meta:
        model = FamilyMember
        fields = [
            "id",
            "owner_id",
            "full_name",
            "relationship",
            "category",
            "family_group",
            "date_of_birth",
            "phone_number",
            "instagram_handle",
            "avatar_url",
            "generation",
            "spouse_id",
            "parent_ids",
            "google_photos_album_url",
        ]


class EventItemSerializer(serializers.ModelSerializer):
    owner_id = serializers.UUIDField(write_only=True, required=False)

    class Meta:
        model = EventItem
        fields = [
            "id",
            "owner_id",
            "title",
            "subtitle",
            "event_date",
            "event_type",
            "member_id",
        ]


class PhotoItemSerializer(serializers.ModelSerializer):
    url = serializers.SerializerMethodField()

    class Meta:
        model = PhotoItem
        fields = ["id", "member_id", "caption", "url", "created_at"]

    def get_url(self, obj):
        request = self.context.get("request")
        if request is not None:
            return request.build_absolute_uri(obj.image.url)
        return obj.image.url
