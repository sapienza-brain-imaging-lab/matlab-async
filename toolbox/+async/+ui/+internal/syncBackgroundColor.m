function syncBackgroundColor (objects)
	% Follow the background color of the container, if the UI utilities are installed

	try %#ok<TRYNC>
		ui.util.syncBackgroundColor(objects);
	end
end
