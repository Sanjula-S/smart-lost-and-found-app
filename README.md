# 🔎 Smart Lost and Found System

A smart Lost and Found management system that helps users report lost or found items and automatically identifies potential matches between them.

## 📌 Overview

The **Smart Lost and Found System (SLFS)** provides a centralized platform where users can report lost and found items and find potential matches based on item information.

The system aims to reduce the time and effort required to manually search for lost items.

## ✨ Features

- 👤 User registration and login
- 📦 Report lost items
- 🔍 Report found items
- 📝 Add item details such as name, category, description, location, date, and color
- 🤖 Automatically identify potential matches
- 📊 Calculate matching scores
- 📱 Mobile application using Flutter
- 🔗 REST API using FastAPI
- 🗄️ MySQL database
- 🖼️ Planned image-based matching

## 🏗️ System Architecture

```text
              ┌─────────────────┐
              │      User       │
              └────────┬────────┘
                       │
                       ▼
              ┌─────────────────┐
              │ Flutter Frontend│
              │ Mobile App      │
              └────────┬────────┘
                       │
                  REST API / JSON
                       │
                       ▼
              ┌─────────────────┐
              │ FastAPI Backend │
              │                 │
              │ Authentication │
              │ Item Management│
              │ Matching Engine │
              └────────┬────────┘
                       │
                       ▼
              ┌─────────────────┐
              │    MySQL DB     │
              │                 │
              │ Users           │
              │ Lost Items      │
              │ Found Items     │
              │ Matches         │
              └─────────────────┘
