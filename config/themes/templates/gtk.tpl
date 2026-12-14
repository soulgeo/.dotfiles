/* Accents */
@define-color accent_color {{accent}};
@define-color accent_bg_color {{accent}};
@define-color accent_fg_color {{bg}};

/* Main window & views */
@define-color window_bg_color alpha({{bg}}, 0.85);
@define-color window_fg_color {{fg}};

@define-color view_bg_color transparent;
@define-color view_fg_color {{fg}};

/* Headerbars & popovers */
@define-color headerbar_bg_color transparent;
@define-color headerbar_fg_color {{fg}};
@define-color headerbar_backdrop_color transparent;
@define-color headerbar_border_color alpha({{fg}}, 0.12);
@define-color headerbar_shade_color transparent;

@define-color popover_bg_color alpha({{bg}}, 0.90);
@define-color popover_fg_color {{fg}};

/* Cards & dialogs */
@define-color card_bg_color alpha({{bg2}}, 0.45);
@define-color card_fg_color {{fg}};
@define-color dialog_bg_color alpha({{bg}}, 0.90);
@define-color dialog_fg_color {{fg}};

/* Sidebars & unfocused backdrop states */
@define-color sidebar_bg_color transparent;
@define-color sidebar_fg_color {{fg}};
@define-color sidebar_backdrop_color transparent;
@define-color sidebar_border_color alpha({{fg}}, 0.12);

@define-color secondary_sidebar_bg_color transparent;
@define-color secondary_sidebar_fg_color {{fg}};
@define-color secondary_sidebar_backdrop_color transparent;
@define-color secondary_sidebar_border_color alpha({{fg}}, 0.12);

/* Semantic status */
@define-color warning_color {{warning}};
@define-color warning_bg_color {{warning}};
@define-color warning_fg_color {{bg}};

@define-color error_color {{warning_alt}};
@define-color error_bg_color {{warning_alt}};
@define-color error_fg_color {{bg}};

@define-color success_color {{success}};
@define-color success_bg_color {{success}};
@define-color success_fg_color {{bg}};

/* GTK 3 compatibility aliases */
@define-color theme_bg_color @window_bg_color;
@define-color theme_fg_color @window_fg_color;
@define-color theme_base_color @view_bg_color;
@define-color theme_text_color @view_fg_color;
@define-color theme_unfocused_bg_color @window_bg_color;
@define-color theme_unfocused_fg_color @window_fg_color;
@define-color theme_unfocused_base_color @view_bg_color;
@define-color theme_unfocused_text_color @view_fg_color;
@define-color theme_selected_bg_color @accent_bg_color;
@define-color theme_selected_fg_color @accent_fg_color;
@define-color borders alpha({{fg}}, 0.12);
@define-color unfocused_borders alpha({{fg}}, 0.12);

/* Single 0.85 layer on the root window; inner panes stay transparent */
window,
window.background,
window.csd,
.background {
  background-color: alpha({{bg}}, 0.85);
}

.navigation-sidebar,
.sidebar,
placessidebar,
headerbar,
.titlebar,
scrolledwindow,
columnview,
listview,
.view {
  background-color: transparent;
}

popover.background > contents,
popover > contents {
  background-color: alpha({{bg}}, 0.90);
}

/* Sharp corners */
*,
check,
radio,
checkbutton check,
radiobutton radio,
button,
entry,
spinbutton,
combobox,
popover,
popover contents,
menu,
.menu,
.context-menu,
menuitem,
menuitem decoration,
window,
window decoration,
headerbar,
notebook,
notebook tab {
  border-radius: 0;
  border-top-left-radius: 0;
  border-top-right-radius: 0;
  border-bottom-right-radius: 0;
  border-bottom-left-radius: 0;
}

scale trough,
scale highlight,
scale fill,
progressbar trough,
progressbar progress {
  border-radius: 8px;
  border-top-left-radius: 8px;
  border-top-right-radius: 8px;
  border-bottom-right-radius: 8px;
  border-bottom-left-radius: 8px;
}

scale slider {
  border-radius: 9999px;
  border-top-left-radius: 9999px;
  border-top-right-radius: 9999px;
  border-bottom-right-radius: 9999px;
  border-bottom-left-radius: 9999px;
}
