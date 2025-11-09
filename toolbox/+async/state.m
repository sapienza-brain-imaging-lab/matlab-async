classdef state < double
	enumeration
		Idle	        (0)
		Waiting			(1)
		Queued			(2)
		Running			(3)
		Cancelling      (4)
		Finished		(5)
		Failed			(6)
		Cancelled		(7)
	end

	methods
		function I = icon (this)
			persistent dict
			if isempty(dict)
				dict = dictionary(...
					async.state.Idle, iconfile("sleep.svg"), ...
					async.state.Waiting, iconfile("preparing.svg"), ...
					async.state.Queued, iconfile("queue.svg"), ...
					async.state.Running, iconfile("spinner.svg"), ...
					async.state.Cancelling, iconfile("spinner.svg"), ...
					async.state.Finished, iconfile("check.svg"), ...
					async.state.Failed, iconfile("error.svg"), ...
					async.state.Cancelled, iconfile("cancelled.svg"));
			end
			I = dict(this);
		end

		function S = uistyle (this, arg)
			arguments
				this	async.state
				arg.IconAlignment = "rightmargin"
			end
			I = icon(this);
			S = matlab.ui.style.Style.empty;
			for i=1:numel(this)
				S(i) = uistyle(Icon=I(i), IconAlignment=arg.IconAlignment);
			end
		end

		function I = uiimage (this, arg)
			arguments
				this(1,1)	async.state
			end

			arguments (Repeating)
				arg
			end

			I = uiimage(arg{:}, ImageSource=icon(this));
		end
	end
end

function fname = iconfile (name)
	fname = fullfile(fileparts(mfilename('fullpath')), '+ui', 'icons', name);
end