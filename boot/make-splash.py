#!/usr/bin/env python3
"""Write the "archmac" Plymouth theme: a password field with a lock, then a progress bar.
Usage: make-splash.py OUTPUT_DIR   (needs rsvg-convert)
Images are drawn for a screen 1920 pixels high; the theme script scales them.
"""
import pathlib, subprocess, sys

out = pathlib.Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)


def png(name, source):
    subprocess.run(['rsvg-convert', '-o', out / f'{name}.png'], input=source, check=True)


def svg(width, height, body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}">{body}</svg>'.encode()


png('lock', svg(44, 44, '<path d="M15 20v-5a7 7 0 0 1 14 0v5" fill="none" stroke="#fff" stroke-opacity=".6" stroke-width="3"/>'
                        '<rect x="10" y="20" width="24" height="17" rx="4" fill="#fff" fill-opacity=".6"/>'))
png('field', svg(520, 72, '<rect x="1.5" y="1.5" width="517" height="69" rx="34.5" fill="#fff" fill-opacity=".10"'
                          ' stroke="#fff" stroke-opacity=".28" stroke-width="2"/>'))
png('bullet', svg(26, 26, '<circle cx="13" cy="13" r="8" fill="#fff"/>'))
png('caps', svg(44, 44, '<path d="M22 6 36 21h-7v9H15v-9H8zM15 34h14v4H15z" fill="#fff" fill-opacity=".8"/>'))
png('wrong', svg(700, 60, '<text x="350" y="40" text-anchor="middle" font-family="Inter, sans-serif" font-size="30"'
                          ' fill="#fff" fill-opacity=".85">Wrong password. Try again.</text>'))
png('track', svg(400, 10, '<rect width="400" height="10" rx="5" fill="#fff" fill-opacity=".18"/>'))
png('bar', svg(400, 10, '<rect width="400" height="10" rx="5" fill="#fff" fill-opacity=".9"/>'))

(out / 'archmac.plymouth').write_text("""[Plymouth Theme]
Name=Arch Mac
Description=Password field and progress bar
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/archmac
ScriptFile=/usr/share/plymouth/themes/archmac/archmac.script
""")
(out / 'archmac.script').write_text("""\
Window.SetBackgroundTopColor(0, 0, 0);
Window.SetBackgroundBottomColor(0, 0, 0);

ratio = Window.GetHeight() / 1920;
middle = Window.GetX() + Window.GetWidth() / 2;

fun load(name)
{
  local.image = Image(name);
  if (ratio > 0.95 && ratio < 1.05) return image;
  return image.Scale(Math.Int(image.GetWidth() * ratio), Math.Int(image.GetHeight() * ratio));
}

# Place an image centered at a share of the screen height.
fun place(image, height, z)
{
  local.sprite = Sprite(image);
  sprite.SetPosition(Math.Int(middle - image.GetWidth() / 2),
                     Math.Int(Window.GetY() + Window.GetHeight() * height - image.GetHeight() / 2), z);
  return sprite;
}

field.image = load("field.png");
field.sprite = place(field.image, 0.5, 1);
field.sprite.SetOpacity(0);
lock.image = load("lock.png");
lock.sprite = Sprite(lock.image);
lock.sprite.SetPosition(Math.Int(middle - field.image.GetWidth() / 2 + lock.image.GetWidth() * 0.4),
                        Math.Int(Window.GetY() + Window.GetHeight() * 0.5 - lock.image.GetHeight() / 2), 3);
lock.sprite.SetOpacity(0);
caps.image = load("caps.png");
caps.sprite = Sprite(caps.image);
caps.sprite.SetPosition(Math.Int(middle + field.image.GetWidth() / 2 - caps.image.GetWidth() * 1.4),
                        Math.Int(Window.GetY() + Window.GetHeight() * 0.5 - caps.image.GetHeight() / 2), 3);
caps.sprite.SetOpacity(0);

bullet.image = load("bullet.png");
bullet.max = 14;
for (i = 0; i < bullet.max; i++)
{
  bullet.sprite[i] = Sprite(bullet.image);
  bullet.sprite[i].SetOpacity(0);
}

track.sprite = place(load("track.png"), 0.5, 1);
track.sprite.SetOpacity(0);
bar.image = load("bar.png");
bar.sprite = place(bar.image, 0.5, 2);
bar.sprite.SetOpacity(0);
bar.width = 0;

wrong.sprite = place(load("wrong.png"), 0.55, 3);
wrong.sprite.SetOpacity(0);

message = Sprite();
asking = 0;    # the field is on the screen
answered = 0;  # a password was entered; if the field comes back, it was wrong
ready = 0;     # the keyboard works, see splash-keyboard.sh
waited = 0;

fun show_bullets(count)
{
  if (count > bullet.max) count = bullet.max;
  for (i = 0; i < bullet.max; i++)
  {
    if (i < count)
    {
      bullet.sprite[i].SetPosition(Math.Int(middle + (i - count / 2) * bullet.image.GetWidth()),
                                   Math.Int(Window.GetY() + Window.GetHeight() * 0.5 - bullet.image.GetHeight() / 2), 2);
      bullet.sprite[i].SetOpacity(1);
    }
    else bullet.sprite[i].SetOpacity(0);
  }
}

# The bar only moves forward.
fun show_bar(share)
{
  local.width = Math.Int(bar.image.GetWidth() * share);
  if (width < bar.image.GetHeight()) width = bar.image.GetHeight();
  if (width > bar.width)
  {
    global.bar.width = width;
    bar.sprite.SetImage(bar.image.Crop(0, 0, width, bar.image.GetHeight()));
  }
  track.sprite.SetOpacity(1);
  bar.sprite.SetOpacity(1);
}

# Until the keyboard works, show the bar instead of a field that ignores typing.
fun show_field()
{
  if (!ready)
  {
    show_bar(waited / (waited + 500));
    return;
  }
  track.sprite.SetOpacity(0);
  bar.sprite.SetOpacity(0);
  field.sprite.SetOpacity(1);
  lock.sprite.SetOpacity(1);
}

fun on_status(status)
{
  if (status != "archmac-keyboard-ready") return;
  global.ready = 1;
  if (asking) show_field();
}

fun on_password(prompt, count)
{
  if (count > 0)
  {
    global.ready = 1;
    global.answered = 0;
  }
  wrong.sprite.SetOpacity(answered);
  global.asking = 1;
  show_field();
  show_bullets(count);
}

fun on_normal()
{
  if (asking) global.answered = 1;
  global.asking = 0;
  wrong.sprite.SetOpacity(0);
  field.sprite.SetOpacity(0);
  lock.sprite.SetOpacity(0);
  caps.sprite.SetOpacity(0);
  show_bullets(0);
}

fun on_refresh()
{
  if (!asking) return;
  if (ready)
  {
    caps.sprite.SetOpacity(Plymouth.GetCapslockState());
    return;
  }
  # About 12 seconds at 50 calls per second, in case the signal never comes.
  global.waited = waited + 1;
  if (waited > 600) global.ready = 1;
  show_field();
}

fun on_progress(time, progress)
{
  if (asking || Plymouth.GetMode() != "boot") return;
  show_bar(progress);
}

fun on_message(text)
{
  local.image = Image.Text(text, 1, 1, 1);
  message.SetImage(image);
  message.SetPosition(Math.Int(middle - image.GetWidth() / 2), Math.Int(Window.GetY() + Window.GetHeight() * 0.6), 4);
  message.SetOpacity(1);
}

fun on_message_hidden(text) { message.SetOpacity(0); }

Plymouth.SetDisplayPasswordFunction(on_password);
Plymouth.SetDisplayNormalFunction(on_normal);
Plymouth.SetRefreshFunction(on_refresh);
Plymouth.SetUpdateStatusFunction(on_status);
Plymouth.SetBootProgressFunction(on_progress);
Plymouth.SetDisplayMessageFunction(on_message);
Plymouth.SetHideMessageFunction(on_message_hidden);
""")
