return {
    id = 'custom-classes-emit_selftest',
    name = 'Custom classes emitters self test',
    version = '0.1.0',
    author = 'Sacred Gear',
    description = 'Automation run of the particle emitters of custom-classes: a copy of Poison Mist (arts/star-mist.json, the file the Sacred Class Editor '
        .. 'writes) starts three emitters of its own design when it is cast; screenshots 0.6, 1.4 and 2.4 s after the cast. Needs a single player '
        .. 'savegame: Sacred.exe -gear-auto -gear-load=N -gear-mods=custom-classes,custom-classes-emit_selftest',
    requires = {'custom-classes'},
    automation = true,
    config = { quit = true },
}
