return {
    id = 'custom-classes-zones_selftest',
    name = 'Custom classes zones self test',
    version = '0.1.0',
    author = 'Sacred Gear',
    description = 'Automation run of the ground zones and sentries of custom-classes: a copy of Poison Mist (arts/fire-ground.json, the file the Sacred '
        .. 'Class Editor writes) leaves burning ground and a sentry when it is cast; checks that creatures in them are hurt. Needs a single player '
        .. 'savegame with a hostile creature on the map: Sacred.exe -gear-auto -gear-load=N -gear-mods=custom-classes,custom-classes-zones_selftest',
    requires = {'custom-classes'},
    automation = true,
    config = { quit = true },
}
