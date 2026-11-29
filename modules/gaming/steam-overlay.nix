# Steam's webhelper (Chromium) draws every Steam window from one GPU thread
# and blocks that thread on each window's vsynced GLX swap.
# A Steam window hidden behind a fullscreen game,
# such as Big Picture or the library,
# gets no frame callbacks, as wl_surface.frame recommends,
# so Xwayland completes its swaps at 1 Hz.
# The in-game overlay waits behind those swaps and drops to about 1 fps.
# Turning off vsync for steamwebhelper alone removes the blocking wait;
# games keep their own vsync.
{
  flake.modules.homeManager.gaming = {
    home.file.".drirc".text = ''
      <driconf>
        <device>
          <application name="Steam webhelper" executable="steamwebhelper">
            <option name="vblank_mode" value="0" />
          </application>
        </device>
      </driconf>
    '';
  };
}
