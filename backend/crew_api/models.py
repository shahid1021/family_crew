import uuid
from django.db import models


class Profile(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    full_name = models.CharField(max_length=150)
    date_of_birth = models.DateField()
    role = models.CharField(max_length=60, default="Admin")
    family_code = models.CharField(max_length=16, blank=True, default="", db_index=True)
    crew_owner = models.ForeignKey(
        "self",
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="joined_members",
    )
    avatar_url = models.TextField(blank=True, default="")
    created_at = models.DateTimeField(auto_now_add=True)

    @property
    def effective_owner_id(self):
        return self.crew_owner_id or self.id

    class Meta:
        db_table = "profiles"


class FamilyMember(models.Model):
    id = models.CharField(primary_key=True, max_length=64)
    owner = models.ForeignKey(
        Profile, on_delete=models.CASCADE, related_name="family_members"
    )
    full_name = models.CharField(max_length=150)
    relationship = models.CharField(max_length=80)
    category = models.CharField(max_length=30, default="family")
    family_group = models.CharField(max_length=80, blank=True, default="My Family")
    date_of_birth = models.DateField()
    phone_number = models.CharField(max_length=40, blank=True, default="")
    instagram_handle = models.CharField(max_length=80, blank=True, default="")
    avatar_url = models.TextField(blank=True, default="")
    generation = models.IntegerField(default=0)
    spouse_id = models.CharField(max_length=64, null=True, blank=True)
    parent_ids = models.JSONField(default=list, blank=True)
    google_photos_album_url = models.TextField(blank=True, default="")
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = "family_members"
        ordering = ["generation", "created_at"]


class EventItem(models.Model):
    id = models.CharField(primary_key=True, max_length=64)
    owner = models.ForeignKey(
        Profile, on_delete=models.CASCADE, related_name="events"
    )
    title = models.CharField(max_length=160)
    subtitle = models.CharField(max_length=160, blank=True, default="")
    event_date = models.DateField()
    event_type = models.CharField(max_length=30, default="other")
    member_id = models.CharField(max_length=64, null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = "events"
        ordering = ["event_date", "created_at"]


class PhotoItem(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    owner = models.ForeignKey(
        Profile, on_delete=models.CASCADE, related_name="photos"
    )
    member_id = models.CharField(max_length=64)
    image = models.FileField(upload_to="family_photos/%Y/%m/")
    caption = models.CharField(max_length=200, blank=True, default="")
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = "photos"
        ordering = ["-created_at"]
