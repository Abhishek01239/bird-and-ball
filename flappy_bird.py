# flappy.py
# Simple Flappy Bird-style game using Pygame
# Written for clarity and easy modification.

import pygame
import sys
import random

# ----------------------------
# Constants / configuration
# ----------------------------
WIDTH, HEIGHT = 400, 600           # Window size
FPS = 60                           # Frames per second
GRAVITY = 0.5                      # Gravity applied each frame
JUMP_STRENGTH = -9                 # Bird's upward velocity on flap
PIPE_SPEED = 3.0                   # How fast pipes move left
PIPE_GAP = 150                     # Vertical gap between top & bottom pipe
PIPE_WIDTH = 70                    # Pipe width
PIPE_FREQUENCY = 1500              # Milliseconds between pipes
GROUND_HEIGHT = 100                # Height of ground from bottom
BIRD_X = WIDTH // 4                # Fixed horizontal position of bird

# Colors
WHITE = (255, 255, 255)
SKY = (135, 206, 235)
GREEN = (76, 187, 23)
DARK_GREEN = (50, 150, 20)
BLACK = (0, 0, 0)
YELLOW = (255, 220, 0)
RED = (200, 30, 30)

# ----------------------------
# Pygame initialization
# ----------------------------
pygame.init()
screen = pygame.display.set_mode((WIDTH, HEIGHT))
pygame.display.set_caption("Flappy — Pygame")
clock = pygame.time.Clock()
font = pygame.font.SysFont("Arial", 28)
big_font = pygame.font.SysFont("Arial", 48)

# ----------------------------
# Helper functions
# ----------------------------
def draw_text(surf, text, size, x, y, center=True, color=BLACK):
    """Draw text on surface. center=True places text centered at (x,y)."""
    if size >= 40:
        f = big_font
    else:
        f = font
    text_surf = f.render(text, True, color)
    text_rect = text_surf.get_rect()
    if center:
        text_rect.center = (x, y)
    else:
        text_rect.topleft = (x, y)
    surf.blit(text_surf, text_rect)

# ----------------------------
# Bird class
# ----------------------------
class Bird:
    def __init__(self):
        self.x = BIRD_X
        self.y = HEIGHT // 2
        self.radius = 14
        self.vel = 0.0
        self.alive = True
        # For collision, we'll use a rect (easier than circle vs rect collisions)
        self.update_rect()

    def update_rect(self):
        self.rect = pygame.Rect(int(self.x - self.radius), int(self.y - self.radius),
                                self.radius * 2, self.radius * 2)

    def flap(self):
        """Make the bird jump upward."""
        self.vel = JUMP_STRENGTH

    def update(self):
        """Apply gravity, update position and rect."""
        self.vel += GRAVITY
        self.y += self.vel
        self.update_rect()

    def draw(self, surf):
        """Draw the bird: simple circle with a little wing."""
        # Body
        pygame.draw.circle(surf, YELLOW, (int(self.x), int(self.y)), self.radius)
        # Eye
        pygame.draw.circle(surf, BLACK, (int(self.x + 5), int(self.y - 4)), 3)
        # Wing (rotates slightly based on velocity)
        wing_offset = int(max(-6, min(6, self.vel)))
        pygame.draw.ellipse(surf, (220, 180, 0), (self.x - self.radius, self.y + wing_offset,
                                                 self.radius * 2, self.radius // 1.2))

# ----------------------------
# Pipe class
# ----------------------------
class Pipe:
    def __init__(self):
        # Spawn off the right side
        self.x = WIDTH + 10
        # Randomly choose gap center between a safe margin
        margin = 50
        gap_y = random.randint(margin + PIPE_GAP//2, HEIGHT - GROUND_HEIGHT - margin - PIPE_GAP//2)
        self.top_rect = pygame.Rect(self.x, 0, PIPE_WIDTH, gap_y - PIPE_GAP//2)
        bottom_top = gap_y + PIPE_GAP//2
        self.bottom_rect = pygame.Rect(self.x, bottom_top, PIPE_WIDTH, HEIGHT - bottom_top - GROUND_HEIGHT)
        self.passed = False  # Whether bird has passed this pipe (for scoring)

    def update(self):
        """Move pipe left and update rects' x positions."""
        self.x -= PIPE_SPEED
        self.top_rect.x = int(self.x)
        self.bottom_rect.x = int(self.x)

    def draw(self, surf):
        """Draw pipe pair with a darker edge to look nicer."""
        # Top pipe
        pygame.draw.rect(surf, GREEN, self.top_rect)
        pygame.draw.rect(surf, DARK_GREEN, self.top_rect, 4)
        # Bottom pipe
        pygame.draw.rect(surf, GREEN, self.bottom_rect)
        pygame.draw.rect(surf, DARK_GREEN, self.bottom_rect, 4)

    def off_screen(self):
        return self.x + PIPE_WIDTH < 0

# ----------------------------
# Game functions & state
# ----------------------------
def reset_game():
    """Create a fresh game state and return it as a dict."""
    state = {}
    state['bird'] = Bird()
    state['pipes'] = []
    state['score'] = 0
    state['running'] = True
    state['game_over'] = False
    state['last_pipe_time'] = pygame.time.get_ticks()
    return state

def check_collisions(bird, pipes):
    """Return True if bird collides with ground, ceiling, or any pipe."""
    # Ground collision
    if bird.y + bird.radius >= HEIGHT - GROUND_HEIGHT:
        return True
    # Ceiling collision
    if bird.y - bird.radius <= 0:
        return True
    # Pipe collisions
    for pipe in pipes:
        if bird.rect.colliderect(pipe.top_rect) or bird.rect.colliderect(pipe.bottom_rect):
            return True
    return False

# ----------------------------
# Main game code
# ----------------------------
def main():
    state = reset_game()

    # Pre-calc ground rect
    ground_rect = pygame.Rect(0, HEIGHT - GROUND_HEIGHT, WIDTH, GROUND_HEIGHT)

    # Game state machine: 'start', 'playing', 'game_over'
    screen_state = 'start'

    while True:
        dt = clock.tick(FPS)  # Controls max FPS and returns ms since last tick

        # ---------- Event handling ----------
        for event in pygame.event.get():
            if event.type == pygame.QUIT:
                pygame.quit()
                sys.exit()

            # Keyboard & mouse input
            if event.type == pygame.KEYDOWN:
                if event.key == pygame.K_SPACE:
                    if screen_state == 'start':
                        screen_state = 'playing'
                        state = reset_game()
                    elif screen_state == 'playing':
                        state['bird'].flap()
                    elif screen_state == 'game_over':
                        screen_state = 'start'
                if event.key == pygame.K_ESCAPE:
                    pygame.quit()
                    sys.exit()

            if event.type == pygame.MOUSEBUTTONDOWN:
                if screen_state == 'start':
                    screen_state = 'playing'
                    state = reset_game()
                elif screen_state == 'playing':
                    state['bird'].flap()
                elif screen_state == 'game_over':
                    screen_state = 'start'

        # ---------- Game logic ----------
        if screen_state == 'playing':
            bird = state['bird']
            pipes = state['pipes']

            # Update bird
            bird.update()

            # Spawn pipes periodically
            now = pygame.time.get_ticks()
            if now - state['last_pipe_time'] > PIPE_FREQUENCY:
                pipes.append(Pipe())
                state['last_pipe_time'] = now

            # Update pipes & remove off-screen
            for pipe in list(pipes):
                pipe.update()
                # Scoring: if pipe passes bird's x and hasn't been counted
                if not pipe.passed and pipe.x + PIPE_WIDTH < bird.x:
                    pipe.passed = True
                    state['score'] += 1
                if pipe.off_screen():
                    pipes.remove(pipe)

            # Check collisions
            if check_collisions(bird, pipes):
                state['game_over'] = True
                screen_state = 'game_over'

        # ---------- Drawing ----------
        # Background sky
        screen.fill(SKY)

        # Draw pipes
        for pipe in state['pipes']:
            pipe.draw(screen)

        # Draw ground
        pygame.draw.rect(screen, (190, 170, 80), ground_rect)  # simple ground color
        # Ground detail lines
        for i in range(0, WIDTH, 40):
            pygame.draw.line(screen, (160, 140, 60), (i, HEIGHT - GROUND_HEIGHT), (i + 20, HEIGHT - GROUND_HEIGHT + 10), 2)

        # Draw bird
        state['bird'].draw(screen)

        # Draw score (if playing or game over)
        if screen_state in ('playing', 'game_over'):
            draw_text(screen, f"Score: {state['score']}", 28, WIDTH - 80, 30, center=False)

        # Draw UI screens
        if screen_state == 'start':
            draw_text(screen, "FLAPPY (Pygame)", 48, WIDTH // 2, HEIGHT // 3, center=True, color=BLACK)
            draw_text(screen, "Press SPACE or Click to flap / start", 24, WIDTH // 2, HEIGHT // 2, center=True)
            draw_text(screen, "Avoid pipes. Press ESC to quit.", 20, WIDTH // 2, HEIGHT // 2 + 40, center=True)
            draw_text(screen, "Tip: change constants at top of file", 16, WIDTH // 2, HEIGHT - 30, center=True)
        elif screen_state == 'game_over':
            draw_text(screen, "GAME OVER", 48, WIDTH // 2, HEIGHT // 3, center=True, color=RED)
            draw_text(screen, f"Final Score: {state['score']}", 28, WIDTH // 2, HEIGHT // 2, center=True)
            draw_text(screen, "Press SPACE or Click to go to Start", 20, WIDTH // 2, HEIGHT // 2 + 40, center=True)
        # If playing, optionally draw instructions briefly
        elif screen_state == 'playing':
            # small instruction in top-left
            draw_text(screen, "SPACE / Click to flap", 16, 10, 10, center=False)

        pygame.display.flip()

# Run game when file executed
if __name__ == "__main__":
    main()
