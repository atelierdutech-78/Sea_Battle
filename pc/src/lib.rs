//! Bataille navale du Commodore 64, pour Windows, macOS et Linux.
//!
//! Le jeu dessine un écran de 40 x 25 caractères comme sur le C64 (`ecran`), et parle
//! le même protocole au même serveur (`reseau`, voir Docker_Server/PROTOCOLE.md).
//! `jeu` suit le déroulement de la version C64 ; `fenetre` le relie au PC.

pub mod amiga;
pub mod amstrad;
pub mod ay;
pub mod donnees;
pub mod donnees_amiga;
pub mod donnees_amstrad;
pub mod ecran;
pub mod fenetre;
pub mod jeu;
pub mod langues;
pub mod ordinateur;
pub mod paula;
pub mod police;
pub mod records;
pub mod reglages;
pub mod regles;
pub mod reseau;
pub mod saisie;
pub mod sid;
pub mod son;
pub mod theme;
