# dodge_blocks.py
import pygame
import sys
import random

# ----------------------------
# Config
# ----------------------------
WIDTH, HEIGHT = 400, 600
FPS = 60
PLAYER_SPEED = 7
BLOCK_SPEED_START = 3
BLOCK_WIDTH = 40
BLOCK_HEIGHT = 40
SPAWN_INTERVAL = 1000  # ms

WHITE = (255,255,255)
BLACK = (0,0,0)
RED = (200,30,30)
BLUE = (50,150,255)

pygame.init()
screen = pygame.display.set_mode((WIDTH, HEIGHT))
pygame.display.set_caption("Dodge the Falling Blocks")
clock = pygame.time.Clock()
font = pygame.font.SysFont("Arial",28)

# ----------------------------
# Player
# ----------------------------
class Player:
    def __init__(self):
        self.width = 50
        self.height = 20
        self.x = WIDTH // 2 - self.width//2
        self.y = HEIGHT - self.height - 10
        self.rect = pygame.Rect(self.x, self.y, self.width, self.height)

    def move(self, dx):
        self.x += dx
        self.x = max(0, min(WIDTH - self.width, self.x))
        self.rect.x = self.x

    def draw(self, surf):
        pygame.draw.rect(surf, BLUE, self.rect)

# ----------------------------
# Falling Block
# ----------------------------
class Block:
    def __init__(self, speed):
        self.x = random.randint(0, WIDTH - BLOCK_WIDTH)
        self.y = -BLOCK_HEIGHT
        self.speed = speed
        self.rect = pygame.Rect(self.x, self.y, BLOCK_WIDTH, BLOCK_HEIGHT)

    def update(self):
        self.y += self.speed
        self.rect.y = int(self.y)

    def draw(self, surf):
        pygame.draw.rect(surf, RED, self.rect)

# ----------------------------
# Game loop
# ----------------------------
def main():
    player = Player()
    blocks = []
    score = 0
    block_speed = BLOCK_SPEED_START
    last_spawn_time = pygame.time.get_ticks()
    running = True

    while running:
        dt = clock.tick(FPS)
        screen.fill(WHITE)

        # Events
        for event in pygame.event.get():
            if event.type == pygame.QUIT:
                pygame.quit(); sys.exit()

        # Player movement
        keys = pygame.key.get_pressed()
        if keys[pygame.K_LEFT]:
            player.move(-PLAYER_SPEED)
        if keys[pygame.K_RIGHT]:
            player.move(PLAYER_SPEED)

        # Spawn blocks
        now = pygame.time.get_ticks()
        if now - last_spawn_time > SPAWN_INTERVAL:
            blocks.append(Block(block_speed))
            last_spawn_time = now
            # Increase speed gradually
            block_speed += 0.1

        # Update blocks
        for block in list(blocks):
            block.update()
            block.draw(screen)
            if block.rect.top > HEIGHT:
                blocks.remove(block)
                score += 1
            if block.rect.colliderect(player.rect):
                running = False

        # Draw player
        player.draw(screen)

        # Draw score
        score_surf = font.render(f"Score: {score}", True, BLACK)
        screen.blit(score_surf, (10,10))

        pygame.display.flip()

    # Game Over
    screen.fill(WHITE)
    over_surf = font.render(f"GAME OVER! Score: {score}", True, RED)
    screen.blit(over_surf, (WIDTH//2 - over_surf.get_width()//2, HEIGHT//2))
    pygame.display.flip()
    pygame.time.wait(3000)

if __name__ == "__main__":
    main()
