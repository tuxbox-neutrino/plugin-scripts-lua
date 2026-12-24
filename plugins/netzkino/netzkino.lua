--[[
	Netzkino-Plugin

	The MIT License (MIT)

	Copyright (c) 2014 Marc Szymkowiak 'Ezak91' marc.szymkowiak91@googlemail.com
	for release-version

	Copyright (c) 2014 micha_bbg, svenhoefer, bazi98 an many other db2w-user
	with hints and codesniplets for db2w-Edition

	Copyright (C) 2026 Tuxbox-Project (fixes)

	Permission is hereby granted, free of charge, to any person obtaining a copy
	of this software and associated documentation files (the "Software"), to deal
	in the Software without restriction, including without limitation the rights
	to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
	copies of the Software, and to permit persons to whom the Software is
	furnished to do so, subject to the following conditions:
	The above copyright notice and this permission notice shall be included in all
	copies or substantial portions of the Software.

	THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
	IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
	FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
	AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
	LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
	OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
	SOFTWARE.
]]

caption = "Netzkino HD"
local json = require "json"
local base_url = "https://api.netzkino.de.simplecache.net/capi-2.0a/"

function getdata(Url,outputfile,Postfields,pass_headers,httpheaders)
	if Url == nil then return nil end
	if Curl == nil then
		Curl = curl.new()
	end

	if Url:sub(1, 2) == '//' then
		Url =  'https:' .. Url
	end

	local ret, data = Curl:download{ url=Url, A="Mozilla/5.0",connectTimeout=6,maxRedirs=5,
		followRedir=true,postfields=Postfields,header=pass_headers,o=outputfile,httpheader=httpheaders }
	if ret == CURL.OK then
		if outputfile then
			return 1
		end
		return data
	else
		return nil
	end
end

-- the answer of the server as a table; nil when none came or when it holds no
-- list of that name, an error page for example
function get_list(url, name)
	local s = getdata(url);
	if s == nil then
		return nil
	end
	local ok, t = pcall(json.decode, json, s);
	if ok and type(t) == "table" and type(t[name]) == "table" then
		return t
	end
	return nil
end

--Objekte
function script_path()
	local str = debug.getinfo(2, "S").source:sub(2)
	return str:match("(.*/)")
end

ret = nil -- global return value
function key_home(a)
	ret = MENU_RETURN["EXIT"]
	return ret
end

function key_setup(a)
	ret = MENU_RETURN["EXIT_ALL"]
	return ret
end

-- ####################################################################
-- function from http://lua-users.org/wiki/BaseSixtyFour

-- character table string
local b='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'

-- decode
function dec(data)
	data = string.gsub(data, '[^'..b..'=]', '')
	return (data:gsub('.', function(x)
	if (x == '=') then return '' end
	local r,f='',(b:find(x)-1)
	for i=6,1,-1 do r=r..(f%2^i-f%2^(i-1)>0 and '1' or '0') end
	return r;
	end):gsub('%d%d%d?%d?%d?%d?%d?%d?', function(x)
	if (#x ~= 8) then return '' end
	local c=0
	for i=1,8 do c=c+(x:sub(i,i)=='1' and 2^(8-i) or 0) end
	return string.char(c)
	end))
end
-- ####################################################################

function decodeImage(b64Image)
	local imgTyp = b64Image:match("data:image/(.-);base64,")
	local repData = "data:image/" .. imgTyp .. ";base64,"
	local b64Data = string.gsub(b64Image, repData, "");

	local tmpImg = os.tmpname()
	local retImg = tmpImg .. "." .. imgTyp

	local f = io.open(retImg, "w+")
	f:write(dec(b64Data))
	f:close()
	os.remove(tmpImg)

	return retImg
end

function init()
	-- set collectgarbage() interval from 200 (default) to 50
	collectgarbage('setpause', 50)

	categories = {};
	movies = {};
	n = neutrino();
	page = 1;
	max_page = 1;
	last_category_id = 1;
	selected_category_id = 0;
	selected_movie_id = 0;
	selected_stream_id = 0;
	mode = 0;
	config_dir = "/var/tuxbox/config";
	if DIR and DIR.CONFIGDIR then
		config_dir = DIR.CONFIGDIR;
	end
	config_file = config_dir .. "/netzkino.conf";

	-- use netzkino icon placed in same dir as the plugin ...
	--netzkino_png = script_path() .. "netzkino.png"
	-- ... or use icon placed in one of neutrino's icon dirs
	--netzkino_png = "netzkino"
	-- ... or use a base64 encoded icon
	netzkino_png = decodeImage("data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAIAAABvFaqvAAAAA3NCSVQICAjb4U/gAAAAYnpUWHRSYXcgcHJvZmlsZSB0eXBlIEFQUDEAAHicVcixDYAwDADB3lN4hHccHDIOQgFFQoCyf0EBDVee7O1so696j2vrRxNVVVXPkmuuaQFmXgZuGAkoXy38TEQNDyseBiAPSLYUyXpQ8HMAAAL2SURBVDiNrZU7b1xVEMf/c869d++192FlN944rGPHdiIFCSmKeBQgREFBRUNDxQegoEWiT0FHg0QBVdpIfACqNJESKWmiBCSkOGZtL3i9jvZ57z2PGYrdldeLnUTCo1Odx+/M/GfmHPr67t84D1PnQnkzEJGA/geIFKmAvTfDbiypsPdQryAGp7oAqLyzI91dMQNL8Yc310jcwOqWKXZUVQGAvA5EypvUNh+BlLpwNazUAyZZIq8K3H9ZyffCQesg3kKYQPjs0Ii8Se2L+yitxJsfRUsrBIiwkMo98qCcV98ehlXae+iyAYjOBoFs8xGW1pNL18Q769lT8MnlET3/rRG97OcyzKwtrqbFNbf7WE4GNwMilXd2QCq5dI2dKxbUZzdKn9Y7P3331e1vvxl0WsZjZCS3NlnehC6Yw23Q8fFjjYiUdHdVdVOYveDWevmLd+Lx0vWNK14wsmK9EEHYqeoGH/xO9S3xPOcROZOKGYXlOoSJ0O7l3//4yw8/36ldrA37XevYeJnIIhJVlsVbmx4rNQUR2IwQLRJBmJXw0/1h8/Lnyx98uVK/sNfuOu8hLDwZYEZUFDM6Pf3eO2cysB/fO8zS0UCTCABh50yqxGNck6TZu1m5pyCBChPNJogWAB6XG4noKJl4rqMwLtL4DgIp7ThXYfzfrEkQL5AumN4/AAECyFyCITKeB2B6bZAKkzKmm47zJ8xUafDRNimNVxqpwHe2qdKQmeKeqSPhqLYOl2XtF6QmIROh1/5zrNGUorNOE6Yf1a7OdskJsYkQvHXL/fUgI4praxruj/3B7V93xJsOl+WQlQ6zo6YcPAtW3yOlzwRBJExKuPK+232c9lu6utFVF+/tJ84gSgI/bJujbeS9YPXdcLEifKJp57tfhIOkpDc/NofPfeuJ32dEJe+t8TkAqjSixk1Seo5yCmgMI0JheYvq123aE5sqEQqTcKFCwiI894CcDZrgWISDeBHx4mSG3fxr9kagqXev2TC1c/tF/gU5kpOQwApURgAAAABJRU5ErkJggg==");
end

--Kategorien anzeigen
function get_categories()
	local h = hintbox.new{caption=caption, text="Kategorien werden geladen ...", icon=netzkino_png};
	h:paint();

	local j_table = get_list(base_url .. "index.json?d=www", "categories");

	if j_table == nil then
		h:hide();
		messagebox.exec{title="Fehler", text="Die Kategorien konnten nicht geladen werden.\nBitte die Internetverbindung prüfen.", icon="error", timeout=5, buttons={"ok"}}
	else
		local j_categories = j_table.categories
		local j = 1;
		for i = 1, #j_categories do
			local cat = j_categories[i];
			if cat ~= nil then
				-- Kategorie 9  -> keine Streams
				-- todo remove Kategorie 6481 & 6491(altes Glueckskino & Glueckskino) -> keine Streams
				if cat.id ~= 9 then
					categories[j] =
					{
						id           = j;
						category_id = cat.id;
						title        = cat.title;
						post_count   = cat.post_count;
					};
					j = j + 1;
				end
			end
		end
		h:hide();

		page = 1;
		if j > 1 then
			get_categories_menu();
		else
			messagebox.exec{title="Fehler", text="Keinen Kategorien gefunden!", icon="error", timeout=5, buttons={"ok"}}
		end
	end
end

-- Erstellen des Kategorien-Menü
function get_categories_menu()
	selected_category_id = 0;
	m_categories = menu.new{name=""..caption.." Kategorien", icon=netzkino_png};

	m_categories:addKey{directkey=RC["home"], id="home", action="key_home"}
	m_categories:addKey{directkey=RC["setup"], id="setup", action="key_setup"}
	m_categories:addItem{type="separator"};

	for index, category_detail in pairs(categories) do
		local count = "(" .. category_detail.post_count .. ")"
		m_categories:addItem{type="forwarder", value=count, action="set_category", id=index, name=category_detail.title};
	end
	m_categories:exec()
	-- Alle Menüs verlassen
	if ret == MENU_RETURN["EXIT_ALL"] then
		return ret
	elseif tonumber(selected_category_id) ~= 0 then
		get_movies(selected_category_id);
	end
end

-- Setzen der ausgewählten Kategorie
function set_category(_id)
	selected_category_id = tonumber(_id);
	return MENU_RETURN["EXIT_ALL"];
end

-- Filme zur Kategorie laden (variabel Pro Seite)
function get_movies(_id)
	local index = tonumber(_id);
	local page_nr = tonumber(page);
	movies = {};

	last_category_id = index;

	local sh = n:FontHeight(FONT.MENU)
	local items = math.floor(580/sh - 4);
	if items > 10 then
		items = 10 -- because of 10 hotkeys
	end

	local h = hintbox.new{caption=caption, text="Kategorie wird geladen ...", icon=netzkino_png};
	h:paint();

	local j_table = get_list(base_url .. "categories/" .. categories[index].category_id .. ".json?d=www" .. "&count=" .. items .. "d&page=" .. page_nr .. "&custom_fields=Streaming", "posts");

	if j_table == nil then
		h:hide();
		messagebox.exec{title="Fehler", text="Die Filme konnten nicht geladen werden.\nBitte die Internetverbindung prüfen.", icon="error", timeout=5, buttons={"ok"}}
	else
		max_page = tonumber(j_table.pages);
		local posts = j_table.posts

		j = 1;
		for i = 1, #posts do
			local j_streaming = nil;
			local custom_fields = posts[i].custom_fields
			if custom_fields ~= nil then
				local stream = custom_fields.Streaming
				if stream ~= nil then
					j_streaming = stream[1]
				end
			end

			if j_streaming ~= nil then
				j_title = posts[i].title
				j_content = posts[i].content

				local thumbnail = posts[i].thumbnail
				if thumbnail then
					j_cover = thumbnail
				end

				movies[j] =
				{
					id      = j;
					title   = j_title;
					content = j_content;
					cover   = j_cover;
					stream  = j_streaming;
				};
				j = j + 1;
			end
		end
		h:hide();

		if j > 1 then
			get_movies_menu(index);
		else
			messagebox.exec{title="Fehler", text="Keinen Stream gefunden!", icon="error", timeout=5, buttons={"ok"}}
			get_categories();
		end
	end
end

--Auswahlmenü der Filme anzeigen
function get_movies_menu(_id)
	local index = tonumber(_id);
	local menu_title = caption .. ": " .. categories[index].title;
	selected_movie_id = 0;

	m_movies = menu.new{name=menu_title, icon=netzkino_png};

	m_movies:addKey{directkey=RC["home"], id="home", action="key_home"}
	m_movies:addKey{directkey=RC["setup"], id="setup", action="key_setup"}

	if max_page > 1 then
		local aktPage = tostring(page);
		local maxPage = tostring(max_page);
		local sText = "Seite " .. aktPage .. " von " .. maxPage
		m_movies:addItem{type="subhead", name=sText};
	end
	if page < max_page or page > 1 then
		m_movies:addItem{type="separator"};
	end
	if page < max_page then
		m_movies:addItem{type="forwarder", name="Nächste Seite", action="set_movie", id="-2", icon="blau", directkey=RC["blue"]};
		m_movies:addKey{directkey=RC["page_down"], action="set_movie", id="-2"}
		m_movies:addKey{directkey=RC["right"], action="set_movie", id="-2"}
	end
	if page > 1 then
		m_movies:addItem{type="forwarder", name="Vorherige Seite", action="set_movie", id="-1", icon="gelb", directkey=RC["yellow"]};
		m_movies:addKey{directkey=RC["page_up"], action="set_movie", id="-1"}
		m_movies:addKey{directkey=RC["left"], action="set_movie", id="-1"}
	end
	if page < max_page or page > 1 then
		m_movies:addItem{type="separatorline"};
	end
	m_movies:addItem{type="separator"};

	local d = 0 -- directkey
	local _icon = ""
	local _directkey = ""
	for index, movie_detail in pairs(movies) do
		d = d + 1
		if d < 10 then
			_icon = d
			_directkey = RC["".. d ..""]
		elseif d == 10 then
			_icon = "0"
			_directkey = RC["0"]
		else
			-- reset
			_icon = ""
			_directkey = ""
		end
		m_movies:addItem{type="forwarder", action="set_movie", id=index, name=conv_utf8(movie_detail.title), icon=_icon, directkey=_directkey };
	end
	m_movies:exec()

	-- Alle Menüs verlassen
	if ret == MENU_RETURN["EXIT_ALL"] then
		return ret
	-- Zurück zum Kategorien-Menü
	elseif selected_movie_id == 0 then
		get_categories();
	-- Vorherige Seite laden
	elseif selected_movie_id == -1 then
		page = page - 1;
		get_movies(last_category_id);
	-- Nächste Seite laden
	elseif selected_movie_id == -2 then
		page = page + 1;
		get_movies(last_category_id);
	-- Filminfo anzeigen
	else
		show_movie_info(selected_movie_id);
	end
end

--Setzen des ausgewählten Films
function set_movie(_id)
	selected_movie_id = tonumber(_id);
	return MENU_RETURN["EXIT_ALL"];
end

-- Filminfos anzeigen
function show_movie_info(_id)

	local index = tonumber(_id);
	selected_stream_id = 0;
	mode = 0;

	local spacer = 8;
	local x  = 150;
	local y  = 70;
	local dx = 1000;
	local dy = 600;
	local ct1_x = 240;

	local window_title = caption .. "* " .. movies[index].title;
	w = cwindow.new{x=x, y=y, dx=dx, dy=dy, title=conv_utf8(window_title), icon=netzkino_png, btnRed="Film abspielen", btnGreen="Film downloaden" };
	local tmp_h = w:headerHeight() + w:footerHeight();
	ct1 = ctext.new{parent=w, x=ct1_x, y=20, dx=dx-ct1_x-2, dy=dy-tmp_h-40, text=conv_utf8(movies[index].content), mode = "ALIGN_TOP | ALIGN_SCROLL | DECODE_HTML"};

	if movies[index].cover ~= nil then
		getPicture(conv_utf8(movies[index].cover));

		local pic_x =  20
		local pic_y =  35
		local pic_w = 190
		local pic_h = 260
		local tmp_w;
		tmp_w, tmp_h = n:GetSize("/tmp/netzkino_cover.jpg");
		if tmp_w < pic_w then
			pic_x = (ct1_x - tmp_w) / 2;
		else
			pic_x = (ct1_x - pic_w) / 2;
		end
		cpicture.new{parent=w, x=pic_x, y=pic_y, dx=pic_w, dy=pic_h, image="/tmp/netzkino_cover.jpg"}
	end

	w:paint();
	ret = getInput(index);
	w:hide();

	if ret == MENU_RETURN["EXIT_ALL"] then
		return ret
	elseif selected_stream_id == 0 then
		get_movies(last_category_id);
	elseif selected_stream_id ~= 0 and mode == 1 then
		stream_movie(selected_stream_id);
		collectgarbage();
		get_movies(last_category_id);
	elseif selected_stream_id ~= 0 and mode == 2 then
		download_stream(selected_stream_id);
		collectgarbage();
		get_movies(last_category_id)
	end
end

function get_timing_menu()
	local ret = 0

	local conf = io.open(config_dir .. "/neutrino.conf", "r")
	if conf then
		for line in conf:lines() do
			local key, val = line:match("^([^=#]+)=([^\n]*)")
			if (key) then
				if key == "timing.menu" then
					if (val ~= nil) then
						ret = val;
					end
				end
			end
		end
		conf:close()
	end

	return ret
end

--auf Tasteneingaben reagieren
function getInput(_id)
	local index = tonumber(_id);
	local i = 0
	local d = 500 -- ms
	local t = (get_timing_menu() * 1000) / d
	if t == 0 then
		t = -1 -- no timeout
	end
	repeat
		i = i + 1
		msg, data = n:GetInput(d)
		if msg >= RC["0"] and msg <= RC.MaxRC then
			i = 0 -- reset timeout
		end
		-- Taste Rot startet Stream
		if (msg == RC['ok']) or (msg == RC['red']) then
			selected_stream_id = index;
			mode = 1;
			break;
		-- Taste Gruen startet Download
		elseif (msg == RC['green']) then
			selected_stream_id = index;
			mode = 2;
			break;
		elseif (msg == RC['up'] or msg == RC['page_up']) then
			ct1:scroll{dir="up"};
		elseif (msg == RC['down'] or msg == RC['page_down']) then
			ct1:scroll{dir="down"};
		end
	-- Taste Exit oder Menü beendet das Fenster
	until msg == RC['home'] or msg == RC['setup'] or i == t;

	if msg == RC['setup'] then
		return MENU_RETURN["EXIT_ALL"]
	end
end

--herunterladen des Bildes
function getPicture(_picture)
	local fname = "/tmp/netzkino_cover.jpg";
	getdata(_picture,fname)
end

--Stream starten
function stream_movie(_id)
	local index = tonumber(_id);
	local stream_name = conv_utf8(movies[index].stream);
	video = video.new()
	video:PlayFile(conv_utf8(movies[index].title), "https://pmd.netzkino-seite.netzkino.de/" .. stream_name ..".mp4");
end

-- wraps a value so that the shell reads it as exactly one word
function shell_quote(s)
	return "'" .. s:gsub("'", "'\\''") .. "'"
end

-- a title as the name of a file: a slash would name a directory
function title_to_filename(title)
	return (title:gsub("/", "-"):gsub("%c", " "))
end

-- percent-encodes the path of a film; the slashes between its parts stay
function encode_path(path)
	return (path:gsub("[^A-Za-z0-9%-%._~/]", function(c)
		return string.format("%%%02X", c:byte())
	end))
end

-- the shell command that shows a text on the TV through the web server of the
-- box; a proxy from the environment must not take the request
function popup_command(text)
	local wc = configfile.new();
	wc:loadConfig(config_dir .. "/nhttpd.conf");
	local url = string.format("http://127.0.0.1:%d/control/message?popup=%s",
		wc:getInt32("WebsiteMain.port", 80), Curl:encodeUri(text));
	return "curl -s -m 10 --noproxy '*' -o /dev/null " .. shell_quote(url);
end

-- an error page of the server starts with "<", a film never does
function is_error_page(file)
	local f = io.open(file, "rb")
	local first = f and f:read(1)
	if f then
		f:close()
	end
	return first == "<"
end

--Stream downloaden
function download_stream(_id)

	local index = tonumber(_id);
	local title = conv_utf8(movies[index].title);
	local url = "https://pmd.netzkino-seite.netzkino.de/" .. encode_path(conv_utf8(movies[index].stream)) .. ".mp4";

	local d_path = nil;
	local cf = io.open(config_file, "r")
	if cf then
		for line in cf:lines() do
			d_path = line:match("download_path=(.-);") or d_path;
		end
		cf:close();
	end
	if d_path == nil then
		local nc = configfile.new();
		nc:loadConfig(config_dir .. "/neutrino.conf");
		d_path = nc:getString("network_nfs_recordingdir", "/media/sda1/movies/");
	end

	local movie_file = d_path .. "/" .. title_to_filename(title) .. ".mp4";

	-- curl would take an error page saved under this name for the start of the
	-- film and append the rest
	if is_error_page(movie_file) then
		os.remove(movie_file)
	end

	local h = hintbox.new{caption=caption, text="Download: " .. title, icon=netzkino_png}
	h:paint()
	local i = 0
	repeat
		i = i + 1
		msg, data = n:GetInput(500)
	until msg == RC.ok or msg == RC.home or i == 4 -- 2 seconds
	print("downloading " .. movie_file .. " " .. url)
	-- The shell reports a failure: curl runs on in the background, and its
	-- result comes long after this call has returned. Without --fail curl
	-- would save the error page of the server as the film. The server answers
	-- 416 when the file is complete already, which some versions of curl take
	-- for a failure.
	os.execute("{ code=$(curl --fail -L --proto-redir =https -C - -w '%{http_code}' -o " .. shell_quote(movie_file) .. " " .. shell_quote(url) ..
		') || [ "$code" = 416 ] || { echo ' .. shell_quote("Error while downloading " .. url) .. "; " ..
		popup_command("Download fehlgeschlagen: " .. title) .. "; }; } &")
	h:hide()

end

-- UTF8 in Umlaute wandeln
function conv_utf8(_string)
	if _string ~= nil then
		_string = string.gsub(_string,"\\u0026","&");
		_string = string.gsub(_string,"\\u00a0"," ");
		_string = string.gsub(_string,"\\u00b4","´");
		_string = string.gsub(_string,"\\u00c4","Ä");
		_string = string.gsub(_string,"\\u00d6","Ö");
		_string = string.gsub(_string,"\\u00dc","Ü");
		_string = string.gsub(_string,"\\u00df","ß");
		_string = string.gsub(_string,"\\u00e1","á");
		_string = string.gsub(_string,"\\u00e4","ä");
		_string = string.gsub(_string,"\\u00e8","è");
		_string = string.gsub(_string,"\\u00e9","é");
		_string = string.gsub(_string,"\\u00f4","ô");
		_string = string.gsub(_string,"\\u00f6","ö");
		_string = string.gsub(_string,"\\u00fb","û");
		_string = string.gsub(_string,"\\u00fc","ü");
		_string = string.gsub(_string,"\\u2013","–");
		_string = string.gsub(_string,"\\u201c","“");
		_string = string.gsub(_string,"\\u201e","„");
		_string = string.gsub(_string,"\\u2026","…");
		_string = string.gsub(_string,"&#038;","&");
		_string = string.gsub(_string,"&#8211;","–");
		_string = string.gsub(_string,"&#8212;","—");
		_string = string.gsub(_string,"&#8216;","‘");
		_string = string.gsub(_string,"&#8217;","’");
		_string = string.gsub(_string,"&#8230;","…");
		_string = string.gsub(_string,"&#8243;","″");
		_string = string.gsub(_string,"<[^>]*>","");
		_string = string.gsub(_string,"\\/","/");
		_string = string.gsub(_string,"\\n","");
	end
	return _string
end

--Main
init();
get_categories();
os.execute("rm /tmp/netzkino_*.*");
os.execute("rm /tmp/lua*.png");
collectgarbage();
