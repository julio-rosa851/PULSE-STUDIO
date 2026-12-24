import pytest
from pydantic import ValidationError

from pulse_core.schemas import OrganizationCreate


def test_organization_slug_must_be_normalized():
    with pytest.raises(ValidationError):
        OrganizationCreate(name="Pulse Studio", slug="Pulse Studio")


def test_organization_name_is_trimmed_and_validated():
    payload = OrganizationCreate(name="  Pulse Studio  ", slug="pulse-studio")
    assert payload.name == "Pulse Studio"


def test_organization_name_rejects_only_whitespace():
    with pytest.raises(ValidationError):
        OrganizationCreate(name="   ", slug="pulse-studio")
