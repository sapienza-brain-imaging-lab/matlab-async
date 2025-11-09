function opentlog (file)
	load(file, 'T', '-mat');
	[~,f] = fileparts(file);
	ui(T, Title=f);
end