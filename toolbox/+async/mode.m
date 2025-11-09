function m = mode
	if parallel.internal.pool.isPoolThreadWorker
		m = "thread";
	elseif ~isempty(getCurrentJob)
		m = "process";
	else
		m = "none";
	end
end