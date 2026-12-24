import pytest
from pydantic import ValidationError

from pulse_core.schemas import OrganizationCreate


def test_organization_slug_must_be_normalized():
    with pytest.raises(ValidationError):
        OrganizationCreate(name="Pulse Studio", slug="Pulse Studio")


def test_organization_name_is_trimmed_by_route_not_schema():
    payload = OrganizationCreate(name="  Pulse Studio  ", slug="pulse-studio")
    assert payload.slug == "pulse-studio"
    assert payload.name == "  Pulse Studio  "
