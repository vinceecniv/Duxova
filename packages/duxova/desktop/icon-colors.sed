# Makes a color template of an icon: Dux Shell fills it in when the theme changes, before Dux Icons draws its tiles.
# With the purple theme of Duxova the colors come out (nearly) as drawn. The amber of the Software Depot stays.
s/#F5F0FF/{{colors.primary.dark.hex | lighten: 10.0}}/g
s/#EADDFF/{{colors.primary.dark.hex | lighten: 6.0}}/g
s/#EBDDF5/{{colors.primary.dark.hex | lighten: 6.0}}/g
s/#D0BCFF/{{colors.primary.dark.hex}}/g
s/#BFA3D2/{{colors.primary.dark.hex}}/g
s/#9F7AEA/{{colors.primary.dark.hex | lighten: -17.0}}/g
s/#6B4FBB/{{colors.primary_container.dark.hex}}/g
s/#4F378B/{{colors.primary_container.dark.hex}}/g
s/#2A1F31/{{colors.surface_container_high.dark.hex}}/g
