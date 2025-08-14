# Sounds from opengameart.org and mixkit.co
# Tile map from sparrow666 on opengameart.org
# Font from https://www.dafont.com/minecraft.font

#surface number references
#0 NULL
#1 FAIRWAY
#2 GREENS
#3 SAND
#4 GRASS
#5 WATER
#6 OBSTACLE
#7 HOLE

# Tools for making your own level in the level_making_template folder, implement into levels.txt file

# Tile traits stored in the tile_traits.txt file

require 'gosu'

module ZOrder 
    BACKGROUND, MIDDLE, TOP, GUI = *0..3
end

#used in @levels for each level ball starting position and map
class Level 
    attr_accessor :ballX, :ballY, :level_num, :level_tiles, :decoration_tiles

    def initialize (ballX, ballY, level_num, level_tiles, decoration_tiles)
        @ballX = ballX
        @ballY = ballY
        @level_num = level_num # null not used only for reference purposes in the levels.txt folder array position used in the code
        @level_tiles = level_tiles
        @decoration_tiles = decoration_tiles
    end
end

# Each file split up into 4 sections with individual surface traits
class Tile
    attr_accessor :section1, :section2, :section3, :section4

    def initialize (section1, section2, section3, section4)
        @section1 = section1
        @section2 = section2
        @section3 = section3
        @section4 = section4
    end
end

#DO NOT CHANGE
SCREEN_X = 1920
SCREEN_Y = 1040
BLANK_COLOUR = 0xFFFFFFFF
TILE_MAP = Gosu::Image.load_tiles("./images/golftiles.png", 16, 16, retro: true)
TILE_DIM = 80
TILE_AMOUNT = (SCREEN_Y/TILE_DIM)*(SCREEN_X/TILE_DIM)
# sounds
Swing_sound = Gosu::Sample.new("sounds/Swing.wav")
Put_sound = Gosu::Sample.new("sounds/Putter.wav")
Fairway_sound = Gosu::Sample.new("sounds/Fairway.wav")
Greens_sound = Gosu::Sample.new("sounds/Greens.oga")
Sand_sound = Gosu::Sample.new("sounds/Sand.wav")
Grass_sound = Gosu::Sample.new("sounds/Grass.wav")
Water_sound = Gosu::Sample.new("sounds/Splash.wav")
In_hole_sound = Gosu::Sample.new("sounds/In_hole.mp3")
Background_sound = Gosu::Song.new("sounds/Ambiance.wav")
# ball charactristice
Ballradiusset = 15
# swing strength
Strength1radius = 30
Strength2radius = 20
Strength3radius = 10
Strength1multiplyer = 0.4
Strength2multiplyer = 0.8
Strength3multiplyer = 1.2
Maxstrength = 200
# bounce characteristics
Fairwaymultiplyer = 25
Greensmultiplyer = 40
Grassmultiplyer = 30
Sandmultiplyer = 60
Gravity = 0.03
Radmultiplier = 0.1
Bouncefairway = 2
Bouncegreens = 3
Bouncegrass = 5
Fairwaybounces = 2
Greensbounces = 1
Grassbounces = 1

class GOLF < Gosu::Window

	def initialize
	    super SCREEN_X, SCREEN_Y
	    self.caption = "Golf"
        @levels = read_levels()
        @tile_sections = read_tile_traits()
        # sounds
        @hit_sound = Swing_sound
        Background_sound.play(true)
        # level
        @current_level = 0
        # ball position
        @ballX_start = @levels[@current_level].ballX
        @ballY_start = @levels[@current_level].ballY
        @ballX = @ballX_start
        @ballY = @ballY_start
        # ball charactristice
        @ballradius = 15
        @ballXverlocity = 0
        @ballYverlocity = 0
        # swing strength
        @swingXstrength = 0
        @swingYstrength = 0
        @strengthmultiplyer = 25
        # bounce characteristics
        @bounce_count = 0
        # misc
        @golf_font = Gosu::Font.new(self, "golf_font.ttf", 18)
        @motion = false
        @ball_number = 69
        @hits = 0
        @start_screen = true
        @game_over = false
	end

    def read_tile_traits() # reads tile_traits.txt and inputs into a record which is inputted into an array
        traits_file = File.read("tile_traits.txt").split
        tile_sections = Array.new
        index = 0
        while index < traits_file.length
            section1 = traits_file[index*4].to_i
            section2 = traits_file[index*4+1].to_i
            section3 = traits_file[index*4+2].to_i
            section4 = traits_file[index*4+3].to_i
            tile_section = Tile.new(section1, section2, section3, section4)
            tile_sections << tile_section
            index += 1
        end
        return tile_sections
    end

    def read_levels() # processes data from the levels.txt file and inputs into a record which is inputted into an array
        levels_file = File.read("levels.txt").split
        level_count = levels_file[0].to_i
        levels = Array.new
        index = 0
        while index < level_count * 2
            ballX = levels_file[index * (TILE_AMOUNT + 3) + 1].to_i
            ballY = levels_file[index * (TILE_AMOUNT + 3) + 2].to_i
            level_num = levels_file[index * (TILE_AMOUNT + 3) + 3].to_i
            level_tiles = read_level(levels_file, index)
            decoration_tiles = read_level(levels_file, index + 1)
            level = Level.new(ballX, ballY, level_num, level_tiles, decoration_tiles)
            levels << level
            index += 2
        end
        return levels
    end

    def read_level(levels_file, level) # reads the tile data from the levels.txt file and places into an array
        index = 0
        level_tiles = Array.new
        while index < TILE_AMOUNT
            tile = levels_file[index + (level * TILE_AMOUNT + 3 * level) + 4].to_i
            level_tiles << tile
            index += 1
        end
        return level_tiles # returns array to be stored in the level record
    end
    
    def ball_physics(current_section, motion, levels, current_level, ballX_start, ballY_start) # when the motion variable is true ball will move and change radius with predetermined settings in the gosu cycle
        if motion
            @ballradiusver = @ballradiusver - Gravity
            @ballradius = @ballradius + @ballradiusver # ball gets bigger and smaller in radius to simulate height
            @ballX = @ballX + @ballXverlocity
            @ballY = @ballY + @ballYverlocity
        else
            @ballradius = Ballradiusset # makes sure ball is a consistent size when not moving
        end
        detect_bounce(current_section, levels, current_level, ballX_start, ballY_start) # detects if there is a bounce based on the ball radius and decides what actions should be taken depending on what surface the ball is on in this cycle
        if @ballradius < Ballradiusset
            @motion = false
            @bounce_count = 0
        end
    end

    def swing_strength(mouseX_when_clicked, mouseY_when_clicked, motion) # uses circular functions to calculate the swing strength variables
        if button_down?(Gosu::MsLeft)
            if !motion
                @swingXstrength = mouseX_when_clicked - mouse_x # swing strength the difference between where the screen was clicked and where the mouse is currently
                @swingYstrength = mouseY_when_clicked - mouse_y
                if Maxstrength**2 < @swingXstrength**2 + @swingYstrength**2
                    if @swingYstrength < 0
                        @swingYstrength = -Maxstrength*Math.cos(Math.atan(@swingXstrength/@swingYstrength))
                        @swingXstrength = -Maxstrength*Math.sin(Math.atan(@swingXstrength/@swingYstrength))
                    else
                        @swingYstrength = Maxstrength*Math.cos(Math.atan(@swingXstrength/@swingYstrength))
                        @swingXstrength = Maxstrength*Math.sin(Math.atan(@swingXstrength/@swingYstrength))
                    end
                end
            end
            @pressed = true # pressed variable used for toggling when strength indicator is shown
        else
            @pressed = false
        end
    end

    def draw_map(levels, current_level) # draws each tile and decoration tile onto the screen from the levels array Level records
        yindex = 0
        while yindex < SCREEN_Y/TILE_DIM
            xindex = 0
            while xindex < SCREEN_X/TILE_DIM
                #
                TILE_MAP[levels[current_level].level_tiles[xindex + yindex * SCREEN_X/TILE_DIM]].draw_as_quad( # Background tiles
                    xindex * TILE_DIM, yindex * TILE_DIM, BLANK_COLOUR,
                    xindex * TILE_DIM + TILE_DIM, yindex * TILE_DIM, BLANK_COLOUR,
                    xindex * TILE_DIM, yindex * TILE_DIM + TILE_DIM, BLANK_COLOUR,
                    xindex * TILE_DIM + TILE_DIM, yindex * TILE_DIM + TILE_DIM, BLANK_COLOUR,
                    ZOrder::BACKGROUND)
                TILE_MAP[levels[current_level].decoration_tiles[xindex + yindex * SCREEN_X/TILE_DIM]].draw_as_quad( # Decoration tiles
                    xindex * TILE_DIM, yindex * TILE_DIM, BLANK_COLOUR,
                    xindex * TILE_DIM + TILE_DIM, yindex * TILE_DIM, BLANK_COLOUR,
                    xindex * TILE_DIM, yindex * TILE_DIM + TILE_DIM, BLANK_COLOUR,
                    xindex * TILE_DIM + TILE_DIM, yindex * TILE_DIM + TILE_DIM, BLANK_COLOUR,
                    ZOrder::MIDDLE)
                xindex += 1
            end
            yindex += 1
        end
    end

    def draw_ball(ballX, ballY, ballradius, ball_number) # draws the ball 
        TILE_MAP[ball_number].draw_as_quad(
            ballX-ballradius, ballY-ballradius, BLANK_COLOUR,
            ballX+ballradius, ballY-ballradius, BLANK_COLOUR,
            ballX-ballradius, ballY+ballradius, BLANK_COLOUR,
            ballX+ballradius, ballY+ballradius, BLANK_COLOUR,
            ZOrder::TOP
        )
    end

    def draw_strength_indicator(ballX, ballY, swingXstrength, swingYstrength, ball_number) # draws the 3 strength indicators using balls at varying increments
        if @pressed == true && !@motion
            TILE_MAP[ball_number].draw_as_quad( # ball 1 (closest)
                ballX+(swingXstrength*Strength1multiplyer)-Strength1radius, ballY+(swingYstrength*Strength1multiplyer)-Strength1radius, BLANK_COLOUR,
                ballX+(swingXstrength*Strength1multiplyer)+Strength1radius, ballY+(swingYstrength*Strength1multiplyer)-Strength1radius, BLANK_COLOUR,
                ballX+(swingXstrength*Strength1multiplyer)-Strength1radius, ballY+(swingYstrength*Strength1multiplyer)+Strength1radius, BLANK_COLOUR,
                ballX+(swingXstrength*Strength1multiplyer)+Strength1radius, ballY+(swingYstrength*Strength1multiplyer)+Strength1radius, BLANK_COLOUR,
                ZOrder::TOP
            )
            TILE_MAP[ball_number].draw_as_quad( # ball 2
                ballX+(swingXstrength*Strength2multiplyer)-Strength2radius, ballY+(swingYstrength*Strength2multiplyer)-Strength2radius, BLANK_COLOUR,
                ballX+(swingXstrength*Strength2multiplyer)+Strength2radius, ballY+(swingYstrength*Strength2multiplyer)-Strength2radius, BLANK_COLOUR,
                ballX+(swingXstrength*Strength2multiplyer)-Strength2radius, ballY+(swingYstrength*Strength2multiplyer)+Strength2radius, BLANK_COLOUR,
                ballX+(swingXstrength*Strength2multiplyer)+Strength2radius, ballY+(swingYstrength*Strength2multiplyer)+Strength2radius, BLANK_COLOUR,
                ZOrder::TOP
            )
            TILE_MAP[ball_number].draw_as_quad( # ball 3 (furthest)
                ballX+(swingXstrength*Strength3multiplyer)-Strength3radius, ballY+(swingYstrength*Strength3multiplyer)-Strength3radius, BLANK_COLOUR,
                ballX+(swingXstrength*Strength3multiplyer)+Strength3radius, ballY+(swingYstrength*Strength3multiplyer)-Strength3radius, BLANK_COLOUR,
                ballX+(swingXstrength*Strength3multiplyer)-Strength3radius, ballY+(swingYstrength*Strength3multiplyer)+Strength3radius, BLANK_COLOUR,
                ballX+(swingXstrength*Strength3multiplyer)+Strength3radius, ballY+(swingYstrength*Strength3multiplyer)+Strength3radius, BLANK_COLOUR,
                ZOrder::TOP
            )
        end
    end

    def current_tile(ballX, ballY, levels, current_level, tile_sections) # compares the ball x and y with tile positions to figure out what tile it is over on the current cycle
        yindex = 0
        while yindex < SCREEN_Y/TILE_DIM
            xindex = 0
            while xindex < SCREEN_X/TILE_DIM
                if ballX > xindex * TILE_DIM && ballX < xindex * TILE_DIM + TILE_DIM && ballY > yindex * TILE_DIM && ballY < yindex * TILE_DIM + TILE_DIM
                    section = current_section(yindex, xindex, ballX, ballY, levels, current_level, tile_sections) # figures out what section of the tile it is over
                    return section
                end
                xindex += 1
            end
            yindex += 1
        end
    end

    # figures out what section of the tile it is over by dividing it into 4 quarters
    # returns the decoration tile section x if tile is occupied
    # returns standard tile section x if not
    def current_section(yindex, xindex, ballX, ballY, levels, current_level, tile_sections) 
        if ballX >= xindex * TILE_DIM && ballX <= xindex * TILE_DIM + TILE_DIM/2 && ballY >= yindex * TILE_DIM && ballY <= yindex * TILE_DIM + TILE_DIM/2
            if levels[current_level].decoration_tiles[xindex + yindex * SCREEN_X/TILE_DIM] != 47
                return tile_sections[levels[current_level].decoration_tiles[xindex + yindex * SCREEN_X/TILE_DIM]].section1
            else
                return tile_sections[levels[current_level].level_tiles[xindex + yindex * SCREEN_X/TILE_DIM]].section1
            end
        end
        if ballX >= xindex * TILE_DIM + TILE_DIM/2 && ballX <= xindex * TILE_DIM + TILE_DIM && ballY >= yindex * TILE_DIM && ballY <= yindex * TILE_DIM + TILE_DIM/2
            if levels[current_level].decoration_tiles[xindex + yindex * SCREEN_X/TILE_DIM] != 47
                return tile_sections[levels[current_level].decoration_tiles[xindex + yindex * SCREEN_X/TILE_DIM]].section2
            else
                return tile_sections[levels[current_level].level_tiles[xindex + yindex * SCREEN_X/TILE_DIM]].section2
            end
        end
        if ballX >= xindex * TILE_DIM && ballX <= xindex * TILE_DIM + TILE_DIM/2 && ballY >= yindex * TILE_DIM + TILE_DIM/2 && ballY <= yindex * TILE_DIM + TILE_DIM
            if levels[current_level].decoration_tiles[xindex + yindex * SCREEN_X/TILE_DIM] != 47
                return tile_sections[levels[current_level].decoration_tiles[xindex + yindex * SCREEN_X/TILE_DIM]].section3
            else
                return tile_sections[levels[current_level].level_tiles[xindex + yindex * SCREEN_X/TILE_DIM]].section3
            end
        end
        if ballX >= xindex * TILE_DIM + TILE_DIM/2 && ballX <= xindex * TILE_DIM + TILE_DIM && ballY >= yindex * TILE_DIM + TILE_DIM/2 && ballY <= yindex * TILE_DIM + TILE_DIM
            if levels[current_level].decoration_tiles[xindex + yindex * SCREEN_X/TILE_DIM] != 47
                return tile_sections[levels[current_level].decoration_tiles[xindex + yindex * SCREEN_X/TILE_DIM]].section4
            else
                return tile_sections[levels[current_level].level_tiles[xindex + yindex * SCREEN_X/TILE_DIM]].section4
            end
        end
    end

    def detect_bounce(current_section, levels, current_level, ballX_start, ballY_start) #detects bounce and processes changes to variables / plays sounds
        if @ballradius < Ballradiusset && @motion
            if current_section == 1 # Fairway
                @strengthmultiplyer = Fairwaymultiplyer # manipulates ball verlocity next swing from swing strength
                @hit_sound = Swing_sound # changes swing sound
                Fairway_sound.play # plays bounce sound
                if @bounce_count < Fairwaybounces # certain amount of ounces allowed on surface
                    @ballradiusver = @ballradiusver_noupdate/Bouncefairway # determines the arc size of the ball radius
                    @ballradiusver_noupdate = @ballradiusver # changes constant for the next bounce
                    @ballradius = Ballradiusset
                    @ballXverlocity = @ballXverlocity/Bouncefairway
                    @ballYverlocity = @ballYverlocity/Bouncefairway
                    @bounce_count += 1
                end
            end
            if current_section == 2 # Greens
                @strengthmultiplyer = Greensmultiplyer
                @hit_sound = Put_sound
                Greens_sound.play
                if @bounce_count < Greensbounces
                    @ballradiusver = @ballradiusver_noupdate/Bouncegreens
                    @ballradiusver_noupdate = @ballradiusver
                    @ballradius = Ballradiusset
                    @ballXverlocity = @ballXverlocity/Bouncegreens
                    @ballYverlocity = @ballYverlocity/Bouncegreens
                    @bounce_count += 1
                end
            end
            if current_section == 3 # Sand
                @strengthmultiplyer = Sandmultiplyer
                @ball_number = 79
                @hit_sound = Swing_sound
                Sand_sound.play
            end
            if current_section == 4 # Grass
                @strengthmultiplyer = Grassmultiplyer
                @hit_sound = Swing_sound
                Grass_sound.play
                if @bounce_count < Grassbounces
                    @ballradiusver = @ballradiusver_noupdate/Bouncegrass
                    @ballradiusver_noupdate = @ballradiusver
                    @ballradius = Ballradiusset
                    @ballXverlocity = @ballXverlocity/Bouncegrass
                    @ballYverlocity = @ballYverlocity/Bouncegrass
                    @bounce_count += 1
                end
            end
            if current_section == 5 # Water
                @strengthmultiplyer = Fairwaymultiplyer
                @hit_sound = Swing_sound
                Water_sound.play
                @ballX = ballX_start
                @ballY = ballY_start
            end
            if current_section == 6 # Obstacle
                @hit_sound = Swing_sound
            end
            if current_section == 7 # Hole
                if current_level == @levels.length - 1 # checks for game over
                    @game_over = true # displays game over prompt
                    @start_screen = true # stops all user interface only draws map
                    In_hole_sound.play
                else # sets settings back to the fairway settings for first hit on next level
                    @strengthmultiplyer = Fairwaymultiplyer
                    @hit_sound = Swing_sound
                    In_hole_sound.play
                    @current_level += 1 # changes the level
                    @hits = 0
                    @ballX = levels[@current_level].ballX # sets ball location for next level
                    @ballY = levels[@current_level].ballY
                end
            end

            # THIS IS A PATCH FIX FOR A KNOWN BUG
            # current_section() can sometimes return a nil value for some reason or another
            # not sure if this is because the sections is not being read right by read_tile_traits() or a fault with the current_section() function
            # temporary solution is to apply the fairway settings to a nil section return in the program window
            if current_section == nil && (@ballX > 0 && @ballX < SCREEN_X) && (@ballY > 0 && @ballY < SCREEN_Y)
                @strengthmultiplyer = Fairwaymultiplyer
                @hit_sound = Swing_sound
                Fairway_sound.play
                if @bounce_count < Fairwaybounces
                    @ballradiusver = @ballradiusver_noupdate/Bouncefairway
                    @ballradiusver_noupdate = @ballradiusver
                    @ballradius = Ballradiusset
                    @ballXverlocity = @ballXverlocity/Bouncefairway
                    @ballYverlocity = @ballYverlocity/Bouncefairway
                    @bounce_count += 1
                end
            end
            if current_section == nil # ball out of bounds
                @ballX = levels[current_level].ballX # sets ball back to starting position
                @ballY = levels[current_level].ballY
                @strengthmultiplyer = Fairwaymultiplyer
                @hit_sound = Swing_sound
            end
        end
    end

    def draw_hits(golf_font, hits) # draws how many hits have been taken in the current level
        golf_font.draw_text(hits.to_s, SCREEN_X*0.01, SCREEN_Y*0.01, 100, 2, 2)
    end

    def draw_start_screen(golf_font) # draws start screen picture and press space to continue text when start screen is true and game over is false
        Gosu::Image.new("./images/logo.png", retro: true).draw_as_quad(
            SCREEN_X*0.2, SCREEN_Y*0.1, BLANK_COLOUR,
            SCREEN_X*0.8, SCREEN_Y*0.1, BLANK_COLOUR,
            SCREEN_X*0.2, SCREEN_Y*0.7, BLANK_COLOUR,
            SCREEN_X*0.8, SCREEN_Y*0.7, BLANK_COLOUR,
            ZOrder::GUI)
        golf_font.draw_text("Press Space To Continue", SCREEN_X*0.325, SCREEN_Y*0.8, 100, 3, 3)
    end

    def draw_game_over(golf_font) # draws game over text when @game_over toggle is on
        golf_font.draw_text("Game Over", SCREEN_X*0.375, SCREEN_Y*0.4, 100, 5, 5)
    end

    def draw #draw methods
        if @start_screen
            if @game_over #methods to be run when game_over if toggled true
                draw_game_over(@golf_font)
            else
                draw_start_screen(@golf_font)
            end
            draw_map(@levels, @current_level)
        else # standard gameplay methods
            draw_map(@levels, @current_level) 
            draw_ball(@ballX, @ballY, @ballradius, @ball_number)
            draw_strength_indicator(@ballX, @ballY, @swingXstrength, @swingYstrength, 69)
            draw_hits(@golf_font, @hits)
        end
    end

    def update # updates ball physics, what tile and section the ball is over, and the swing strength
        if !@start_screen
            current_section = current_tile(@ballX, @ballY, @levels, @current_level, @tile_sections)
            swing_strength(@mouseX_when_clicked, @mouseY_when_clicked, @motion)
            ball_physics(current_section, @motion, @levels, @current_level, @ballX_start, @ballY_start)
        end
    end

    def button_down(id) # when the ball is not moving the left mouse button is saved to calculate the swing strength
        case id
        when Gosu::MsLeft
            if !@motion
                @mouseX_when_clicked = mouse_x
                @mouseY_when_clicked = mouse_y
            end
        end
    end

    def button_up(id) 
        case id
        when Gosu::MsLeft # when the left button is released calculate starting verlocies for ball physics
            if !@motion && !@start_screen
                @ballXverlocity = @swingXstrength/@strengthmultiplyer # uses strength multiplier set by the detect bounce function due to the tile traits at the time of the bounce
                @ballYverlocity = @swingYstrength/@strengthmultiplyer
                @ballradiusver = (@ballXverlocity.abs + @ballYverlocity.abs)*Radmultiplier #determins the starting ball radius verlocity
                @ballradiusver_noupdate = @ballradiusver # stores the ball radius verlocity for bounces
                @hits += 1
                @hit_sound.play
                @ball_number = 69
                @motion = true # allows ball motion
            end
        end
        case id
        when Gosu::KbSpace # when space is released start the game
            if !@game_over 
                @start_screen = false
            end
        end
    end
end

GOLF.new.show if __FILE__ == $0