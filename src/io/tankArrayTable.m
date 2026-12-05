function T=tankArrayTable(A,varargin)
% Named columns with the same representation as tankDataTable.
columns=num2cell(A,1);
T=tankDataTable(columns{:},varargin{:});
end
