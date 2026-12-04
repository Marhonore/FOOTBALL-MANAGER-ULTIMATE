class_name StaffMember
extends RefCounted

## Membre du staff : entraîneurs, médecin, kinés, analystes, recruteurs, DS.

const ROLES := {
	"manager": "Manager",
	"ds": "Directeur sportif",
	"coach_physique": "Entraîneur physique",
	"coach_technique": "Entraîneur technique",
	"coach_tactique": "Entraîneur tactique",
	"coach_mental": "Entraîneur mental",
	"medecin": "Médecin",
	"kine": "Kinésithérapeute",
	"analyste": "Analyste",
	"recruteur": "Recruteur",
}

var id := ""
var first_name := ""
var last_name := ""
var role := "coach_physique"
var age := 45
var nationality := ""
var skill := 60
var experience := 50
var club_id := ""


func full_name() -> String:
	return first_name + " " + last_name


func role_label() -> String:
	return str(ROLES.get(role, role))


func to_dict() -> Dictionary:
	return {
		"id": id, "first_name": first_name, "last_name": last_name,
		"role": role, "age": age, "nationality": nationality,
		"skill": skill, "experience": experience, "club_id": club_id,
	}


static func from_dict(d: Dictionary) -> StaffMember:
	var s := StaffMember.new()
	s.id = str(d.get("id", ""))
	s.first_name = str(d.get("first_name", ""))
	s.last_name = str(d.get("last_name", ""))
	s.role = str(d.get("role", "coach_physique"))
	s.age = int(d.get("age", 45))
	s.nationality = str(d.get("nationality", ""))
	s.skill = int(d.get("skill", 60))
	s.experience = int(d.get("experience", 50))
	s.club_id = str(d.get("club_id", ""))
	return s
