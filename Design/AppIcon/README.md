# SimpleCommander app icon

- `AppIcon.svg` is the source for 64 px and larger, `AppIcon-small.svg` a simplified variant for 16 and 32 px.
- `AppIcon-1024.png` is a rendered preview.

After changing the SVGs, rebuild `Source/NimbleCommander/NimbleCommander/Resources/Icon.icns` from this folder (needs
`rsvg-convert`, `brew install librsvg`):

```bash
rm -rf /tmp/Icon.iconset && mkdir /tmp/Icon.iconset && for spec in 16:16x16 32:16x16@2x 32:32x32 64:32x32@2x 128:128x128 256:128x128@2x 256:256x256 512:256x256@2x 512:512x512 1024:512x512@2x; do px=${spec%%:*}; src=AppIcon.svg; [ $px -le 32 ] && src=AppIcon-small.svg; rsvg-convert -w $px -h $px $src -o /tmp/Icon.iconset/icon_${spec#*:}.png; done && iconutil -c icns /tmp/Icon.iconset -o ../../Source/NimbleCommander/NimbleCommander/Resources/Icon.icns
```
