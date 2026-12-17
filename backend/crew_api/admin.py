from django.contrib import admin
from .models import EventItem, FamilyMember, PhotoItem, Profile

admin.site.register(Profile)
admin.site.register(FamilyMember)
admin.site.register(EventItem)
admin.site.register(PhotoItem)
