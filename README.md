# Defenders of Whaaat

### An Arcade-Inspired Space Defense Game with a Custom Physical Controller

## About the Project

**Defenders of Whaaat** is an arcade-inspired space defense game that combines classic spaceship shooters like *Galaga* with cooperative, multitasking gameplay inspired by *Spaceteam* and *Keep Talking and Nobody Explodes*.

Players defend their spacecraft against incoming enemies using a custom physical turret controller. While fighting enemies, players must also monitor and repair various spacecraft systems that experience random malfunctions throughout gameplay.

The project combines game development, physical computing, motion tracking, wireless communication, hardware integration, and user experience design to create a more interactive arcade experience.

## Features

- **Physical Turret Controller:** Physically rotate a custom turret to aim in the game.
- **Motion Tracking:** Phone orientation data is used to control the in-game turret.
- **UDP Communication:** Orientation data is transmitted wirelessly between the phone and computer.
- **Multiple Ammunition Types:** Switch between ammunition designed for regular enemies and shielded enemies.
- **Cloaked Enemies:** Use sonar to reveal hidden enemies.
- **Mini Ships:** Deploy (Voiced!) additional ships to provide offensive support.
- **Ship Malfunctions:** Respond to randomly triggered spacecraft problems.
- **ESP32 Integration:** An ESP32 triggers ship malfunctions during gameplay.
- **Health Restoration:** A traveling support ship provides opportunities to restore health.
- **Arcade-Inspired Gameplay:** Enemy encounters, scoring, combat, and retro-inspired visuals.

## Gameplay & Controls

The player controls a defensive turret positioned on a large battle cruiser at the bottom of the screen.

Enemies approach the spacecraft, requiring players to aim, shoot, select the appropriate ammunition, and use special abilities.

### Player Controls

| Action | Input |
|---|---|
| Aim Turret | Physically rotate the turret |
| Shoot | Button on the turret |
| Reload | Bring the reload rod forward and back |
| Swap Ammunition | Remove the barrel and swap for the other one |
| Shoot Sonar | Other turret button |
| Deploy Mini Ships | Button on control panel |

### Ammunition Types

The game features two ammunition types, each designed for a specific enemy type:

- **Standard Ammunition:** Used to attack regular enemy ships.
- **Shield Ammunition:** Used to attack shielded enemies.

Players must switch between ammunition types depending on the enemies they encounter.

### Special Abilities

- **Sonar:** Reveals cloaked enemies, allowing players to locate and attack them.
- **Mini Ships:** Deploys additional ships that assist with attacking enemies.
- **Health Pickup:** A support ship travels across the screen and provides an opportunity to restore health.

## Ship Malfunctions & Repairs

While defending the spacecraft, players must also respond to random system malfunctions.

An ESP32 triggers these problems, and players must use the physical controller setup to perform the corresponding repair actions.

| Ship Problem |
|---|
| Oxygen |
| Overheating |
| Hangar |
| Power |
| Shields |

These mechanics create an additional layer of gameplay, requiring players to balance offensive combat with spacecraft maintenance.

## Hardware & Physical Controller

A major component of the project is the custom physical turret controller.

Instead of using traditional keyboard aiming, players physically rotate the turret to control the direction of the in-game weapon.

The controller integrates physical inputs with the game's internal systems.

### Hardware Components

- ESP32 microcontroller
- Phone used for orientation tracking
- Physical turret mechanism
- Physical buttons and control inputs
- Computer running the game

### Turret Tracking System

The physical turret uses phone orientation data to control the in-game turret.

The communication process works as follows:

1. The player physically rotates the turret.
2. The phone captures its orientation using quaternion data.
3. The phone transmits orientation information to the computer through UDP.
4. The computer receives and processes the incoming data.
5. The game uses the processed orientation to rotate the in-game turret.

This allows the player's physical movements to directly influence gameplay.

### ESP32 Integration

The ESP32 is responsible for triggering spacecraft malfunctions.

When a malfunction occurs, the player must respond using the corresponding physical repair input.

This connects the physical hardware to the game's internal event system.

## Technical Implementation

The project combines several different systems to create the complete gameplay experience.

### Motion Tracking
Phone-based quaternion orientation tracking allows physical turret movement to control the virtual turret.

### Wireless Communication
UDP is used to transmit orientation data from the phone to the computer.

### Hardware Integration
An ESP32 triggers spacecraft malfunctions, connecting physical hardware events with in-game mechanics.

### Gameplay Systems
The game incorporates enemy behavior, ammunition switching, special abilities, health restoration, ship malfunctions, and repair mechanics.

### Audio & Visual Effects
Sound effects and visual feedback communicate combat events, enemy behavior, damage, and spacecraft malfunctions.

**Technologies and programming languages:** [Add actual languages, game engine, libraries, and development tools used.]

## Visual Design & Audio

The visual direction takes inspiration from classic arcade spaceship games.

### Visual Elements

- Space-themed backgrounds
- Battle cruiser and turret sprites
- Enemy ships and shielded enemies
- Cloaked enemy reveal effects
- Projectile and weapon effects
- Sonar visuals
- Muzzle flashes
- Enemy death explosions
- Colored glows indicating active ship malfunctions
- Screen shake when the player takes damage
- Score and reinforcement pop-ups
- Reload progress indicators

### Audio

Audio provides feedback for different gameplay events.

Sound categories include:

- Weapon firing and reloading
- Ammunition switching
- Sonar activation
- Enemy spawning and destruction
- Cloaked enemy appearances
- Mini ship deployment and firing
- Player damage
- Health restoration
- Ship malfunction alerts
- Menu music and game-over audio

The game also includes audio settings with separate music and sound effect controls, volume sliders, and mute functionality.
