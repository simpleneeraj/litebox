# Design

Canvas: https://claude.ai/artifact/7Ka1otHeYb6a6GULbnhXRw. The app follows its "Server stack" page.

- The project is a stack of servers and each service is one server. Packed together means off. The servers lift apart as the project starts, and start from the bottom.
- Each kind of service has its own parts and front panel, drawn in one `Canvas` per server. A server is redrawn only when its state, selection or appearance changes. Moving it does not redraw it.
- When the window is short, the servers sit closer together, then scroll.
- One window, one project. Projects switch from the title bar. There is no sidebar.
- Details open in the system inspector when a server is selected, and close when it is selected again.
- Without Apple's container tool there is no project to show, so one server stands in for it: a dashed outline when the tool is missing, a blinking lamp while it starts, and yellow when it is too old or didn't start.
- The menu bar symbol is a stack of layers, filled while a project is on.
- Neutral metal colours. Green only means running and yellow only means something needs attention. Both always come with text.
- The app icon is the glass case: a lit bay above two servers inside a glass case, on a slate tile. The green lamp marks the running one. It has a brighter drawing for the tinted icon style. It lives in `App/Resources/AppIcon.icon` and opens in Icon Composer.
- Icons inside the app are SF Symbols. Text uses system text styles. Buttons, menus, inspector and pickers are the system's own.
- Reduce Motion opens the stack without movement.
