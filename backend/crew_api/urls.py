from django.urls import path
from . import views

urlpatterns = [
    path("health/", views.health_check),
    path("profiles/", views.create_or_update_profile),
    path("profiles/<uuid:profile_id>/", views.get_profile),
    path("members/", views.members_view),
    path("members/<str:member_id>/", views.delete_member_view),
    path("events/", views.events_view),
    path("photos/", views.photos_view),
    path("photos/<uuid:photo_id>/", views.delete_photo_view),
]
