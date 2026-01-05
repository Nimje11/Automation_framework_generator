#!/bin/bash
#
#chmod +x setup_framework.sh
# ./setup_complete_framework.sh
#
# Generic Automation Framework Setup Script (FINAL VERSION with All Features)
# Creates the complete directory structure and populates initial files for
# Python + Pytest + Requests + Selenium + SQLAlchemy + GE + Loguru + Email framework.
#

echo "🤖 Starting Generic Automation Framework setup..."
PROJECT_DIR="Generic-automation-framework"

# 1. Create Main Directory and Core Files
mkdir -p $PROJECT_DIR
cd $PROJECT_DIR

echo "Creating core directories and files..."
touch .gitignore README.md Dockerfile requirements.txt

# Create main directories
mkdir -p tests/api tests/ui tests/data config/environments
mkdir -p framework/{api,ui/{page_objects},data,utils}
mkdir -p logs screenshots # Add explicit dirs for artifacts
mkdir -p allure-results # Add explicit dir for Allure

# 2. Populate requirements.txt
cat <<EOT > requirements.txt
pytest
requests
selenium
webdriver-manager
allure-pytest
sqlalchemy
pandas
great-expectations
loguru
# Email and Config Dependencies
pyyaml
EOT

# 3. Populate .gitignore
cat <<EOT > .gitignore
# Python
__pycache__/
*.pyc
venv/
.pytest_cache/

# Test Artifacts
/allure-results/
/screenshots/
/logs/
/framework/data/test_db.sqlite # Ignore the simple DB file
*.zip # Ignore any zipped reports

# Dependencies
/node_modules/

# OS and Editors
.DS_Store
*.swp
EOT

# 4. Populate Config (Minimal example)
cat <<EOT > config/settings.py
# config/settings.py
import os

BASE_API_URL = os.getenv("API_URL", "https://jsonplaceholder.typicode.com")
BASE_UI_URL = os.getenv("UI_URL", "https://google.com")

def get_base_url(domain):
    """Fetches the base URL based on environment variables or defaults."""
    if domain == "api":
        return BASE_API_URL
    elif domain == "ui":
        return BASE_UI_URL
    return None
EOT

cat <<EOT > config/environments/environment.yaml
# config/environments/environment.yaml
environments:
  dev:
    base_url: https://eagleapm-dev.novelis.biz/
    api_url: https://eagleapm-dev.novelis.biz/
    EMAIL_USER: nikeshnimje@gmail.com
    EMAIL_PASSWORD: xnunehyffhhgahoc
    RECEIVER_EMAIL: "nikesh.nimje@konverge.ai, another.recipient@corp.com"
  qa:
    base_url: https://qa.example.com
    api_url: https://api.qa.example.com
    EMAIL_USER: your_email@gmail.com
    EMAIL_PASSWORD: your_password
  prod:
    base_url: https://example.com
    api_url: https://api.example.com
    EMAIL_USER: your_email@gmail.com
    EMAIL_PASSWORD: your_password
EOT

# 5. Populate Framework Adapters and Utilities
echo "Populating framework adapters and utilities..."

# API Client
cat <<EOT > framework/api/http_client.py
# framework/api/http_client.py
import requests
import json

class HttpClient:
    """Standardized Adapter for REST API communication (CRUD)."""
    def __init__(self, base_url):
        self.base_url = base_url
        self.session = requests.Session()

    def get(self, endpoint, params=None):
        url = f"{self.base_url}{endpoint}"
        return self.session.get(url, params=params)

    def post(self, endpoint, data):
        url = f"{self.base_url}{endpoint}"
        headers = {'Content-Type': 'application/json'}
        return self.session.post(url, headers=headers, data=json.dumps(data))

    def put(self, endpoint, data):
        url = f"{self.base_url}{endpoint}"
        headers = {'Content-Type': 'application/json'}
        return self.session.put(url, headers=headers, data=json.dumps(data))

    def delete(self, endpoint):
        url = f"{self.base_url}{endpoint}"
        return self.session.delete(url)
EOT

# UI Adapter (Selenium)
cat <<EOT > framework/ui/browser_adapter.py
# framework/ui/browser_adapter.py
from selenium import webdriver
from selenium.webdriver.common.by import By
from selenium.webdriver.chrome.service import Service
from webdriver_manager.chrome import ChromeDriverManager
from selenium.webdriver.support.ui import WebDriverWait
from selenium.webdriver.support import expected_conditions as EC

class BrowserAdapter:
    """Standardized Adapter for UI interaction using Selenium WebDriver."""
    driver = None

    def __init__(self, driver_type='chrome', headless=True):
        if driver_type.lower() == 'chrome':
            options = webdriver.ChromeOptions()
            if headless:
                options.add_argument("--headless")
                options.add_argument("--no-sandbox")
                options.add_argument("--disable-dev-shm-usage")

            # Auto-install the correct driver
            service = Service(ChromeDriverManager().install())
            self.driver = webdriver.Chrome(service=service, options=options)

        self.driver.implicitly_wait(10)

    def navigate(self, url):
        self.driver.get(url)

    def get_title(self):
        return self.driver.title

    def click(self, by_type, selector, timeout=10):
        wait = WebDriverWait(self.driver, timeout)
        element = wait.until(EC.element_to_be_clickable((by_type, selector)))
        element.click()

    def quit(self):
        if self.driver:
            self.driver.quit()

    BY = By # Expose By constants
EOT

# Data Adapter
cat <<EOT > framework/data/data_adapter.py
# framework/data/data_adapter.py
import pandas as pd
from sqlalchemy import create_engine
import great_expectations as ge

class DataAdapter:
    """Standardized Adapter for Database/Data interactions."""
    # Using a simple SQLite file in the data folder
    def __init__(self, db_url="sqlite:///./framework/data/test_db.sqlite"):
        self.engine = create_engine(db_url)
        self._initialize_db()

    def _initialize_db(self):
        """Creates a simple table for testing Great Expectations."""
        print(f"Initializing dummy data in: {self.engine.url}")
        data = {
            'product_id': [101, 102, 103, 104, 105],
            'product_name': ['Laptop', 'Mouse', 'Keyboard', 'Monitor', 'Tablet'],
            'price': [1200.50, 25.00, 75.00, 300.99, 450.00],
            'in_stock': [True, True, False, True, True],
            'category': ['Electronics', 'Accessories', 'Accessories', 'Electronics', 'Electronics']
        }
        df = pd.DataFrame(data)
        df.to_sql('products', self.engine, if_exists='replace', index=False)
        print("Dummy 'products' table created.")

    def fetch_data(self, table_name, limit=None):
        """Fetches data from a table into a Pandas DataFrame."""
        query = f"SELECT * FROM {table_name}"
        if limit:
            query += f" LIMIT {limit}"

        return pd.read_sql(query, self.engine)

    def validate_data(self, ge_dataframe, expectation_suite_name="basic_product_suite"):
        """
        Runs Great Expectations validation against a GE DataFrame.
        Defines a simple suite on the fly for demonstration.
        """
        ge_dataframe.expect_column_to_exist("product_id")
        ge_dataframe.expect_column_values_to_be_between(column="price", min_value=1, max_value=2000)
        ge_dataframe.expect_column_values_to_not_be_null(column="product_name")
        ge_dataframe.expect_column_distinct_values_to_be_in_set(
            column="category", value_set=["Electronics", "Accessories"]
        )

        results = ge_dataframe.validate()
        return results

    def dispose(self):
        """Closes the database connection."""
        self.engine.dispose()
EOT

# Logging Utility
cat <<EOT > framework/utils/logging_util.py
# framework/utils/logging_util.py
import sys
from loguru import logger

# Remove default logger handler
logger.remove()

# Add a handler for standard output (console)
logger.add(
    sys.stdout,
    colorize=True,
    format="<green>{time:HH:mm:ss.SSS}</green> | <level>{level: <8}</level> | <cyan>{name}</cyan>:<cyan>{function}</cyan>:<cyan>{line}</cyan> - <level>{message}</level>",
    level="INFO"
)

# Add a handler for a file (for permanent records)
LOG_FILE = "logs/test_run.log"
logger.add(
    LOG_FILE,
    rotation="10 MB",
    retention="5 days",
    compression="zip",
    level="DEBUG",
    enqueue=True # Make logging asynchronous/thread-safe
)

# Export the logger instance
custom_logger = logger.bind(name="AUTOMATION_FRAMEWORK")
EOT

# Email Utility (NEW FILE)
cat <<EOT > framework/utils/email_util.py
# framework/utils/email_util.py
import smtplib
import os
import yaml
import mimetypes
from email.message import EmailMessage
from zipfile import ZipFile
import logging

# Use a standard logger for this module for simplicity
logger = logging.getLogger(__name__)
logger.setLevel(logging.INFO)
# Configure handler if not already done by loguru/conftest (for standalone testing)
if not logger.handlers:
    ch = logging.StreamHandler()
    ch.setFormatter(logging.Formatter('%(levelname)s | %(message)s'))
    logger.addHandler(ch)

def send_email_report():
    """Reads environment config, collects reports, zips Allure, and sends the email."""
    # -------------------------------
    # Load environment config
    # -------------------------------
    FRAMEWORK_DIR = os.path.dirname(__file__)
    PROJECT_ROOT = os.path.join(FRAMEWORK_DIR, '..', '..')

    ENV = os.getenv('ENV', 'dev')
    # Path relative to the project root: config/environments/environment.yaml
    CONFIG_PATH = os.path.join(PROJECT_ROOT, 'config/environments/environment.yaml')

    if not os.path.exists(CONFIG_PATH):
        logger.error(f"❌ environment.yaml not found at {CONFIG_PATH}. Skipping email.")
        return False

    try:
        with open(CONFIG_PATH, 'r') as f:
            configs = yaml.safe_load(f)
    except Exception as e:
        logger.error(f"❌ Failed to load config file: {e}")
        return False

    # Note: Assuming the structure is: environments -> dev/prod -> EMAIL_USER/EMAIL_PASSWORD/RECEIVER_EMAIL
    env_data = configs.get('environments', {}).get(ENV, configs.get('environments', {}).get('dev', {}))
    EMAIL_USER = env_data.get('EMAIL_USER')
    EMAIL_PASSWORD = env_data.get('EMAIL_PASSWORD')
    # Default receiver list
    RECEIVER_EMAIL = env_data.get('RECEIVER_EMAIL', "default@recipient.com")

    if not EMAIL_USER or not EMAIL_PASSWORD:
        logger.error("❌ EMAIL_USER or EMAIL_PASSWORD not found in config/env.")
        return False

    # -------------------------------
    # Email configuration
    # -------------------------------
    smtp_server = "smtp.gmail.com"
    port = 587
    receiver_emails = [email.strip() for email in RECEIVER_EMAIL.split(',')]
    sender_email = EMAIL_USER
    password = EMAIL_PASSWORD

    msg = EmailMessage()
    # Updated subject for Pytest/Allure context
    msg['Subject'] = f"✅ Automation Framework Test Report [{ENV}]"
    msg['From'] = sender_email
    msg['To'] = ", ".join(receiver_emails)
    msg.set_content("Hi team,\n\nTest execution is complete. Please find attached reports (Screenshots & Allure Zip).\n\nThanks,\nAutomation Framework")

    # -------------------------------
    # Attach Test Artifacts (Screenshots, Allure Zip)
    # -------------------------------
    artifacts_dir = PROJECT_ROOT

    # 1. Attach screenshots (*.png, *.jpg) found in screenshots directory
    screenshots_dir = os.path.join(artifacts_dir, 'screenshots')
    if os.path.exists(screenshots_dir):
        for root, _, files in os.walk(screenshots_dir):
            for file_name in files:
                if file_name.lower().endswith(('.png', '.jpg', '.jpeg')):
                    file_path = os.path.join(root, file_name)
                    with open(file_path, 'rb') as f:
                        file_data = f.read()
                        mime_type, _ = mimetypes.guess_type(file_path)
                        maintype, subtype = (mime_type.split('/') if mime_type else ('image', 'png'))
                        # Use file's relative path in the email filename to avoid name conflicts
                        email_filename = os.path.relpath(file_path, artifacts_dir).replace(os.path.sep, '_')
                        msg.add_attachment(file_data, maintype=maintype, subtype=subtype, filename=email_filename)
                        logger.info(f"🖼️ Attached screenshot: {file_name}")
    else:
        logger.warning("⚠️ Screenshots directory not found.")


    # 2. Attach Allure report as zip
    allure_dir = os.path.join(artifacts_dir, 'allure-results') # Pytest default folder
    zip_file_path = os.path.join(artifacts_dir, 'allure-results.zip') # Zip file at project root

    if os.path.exists(allure_dir) and os.listdir(allure_dir):
        logger.info("📦 Zipping Allure results folder...")
        try:
            with ZipFile(zip_file_path, 'w') as zipf:
                for root, _, files in os.walk(allure_dir):
                    for file in files:
                        full_path = os.path.join(root, file)
                        arcname = os.path.relpath(full_path, allure_dir)
                        zipf.write(full_path, arcname)

            with open(zip_file_path, 'rb') as f:
                msg.add_attachment(f.read(), maintype='application', subtype='zip', filename='allure-results.zip')
                logger.info("📎 Attached Allure report zip.")
        except Exception as e:
            logger.error(f"❌ Failed to zip/attach Allure report: {e}")
        finally:
            if os.path.exists(zip_file_path):
                 os.remove(zip_file_path)

    else:
        logger.warning("⚠️ Allure results folder not found or is empty. Skipping zip attachment.")


    # -------------------------------
    # Send the email
    # -------------------------------
    logger.info(f"Attempting to send email from {sender_email} to {msg['To']}...")
    try:
        with smtplib.SMTP(smtp_server, port) as server:
            server.starttls()
            server.login(sender_email, password)
            server.send_message(msg)
            logger.info("✅ Email sent successfully!")
            return True
    except Exception as e:
        logger.error(f"❌ Failed to send email: {e}. Check credentials or 'App Passwords' setting.")
        return False
EOT


# 6. Populate conftest.py (The Unifier) - **UPDATED**
cat <<EOT > conftest.py
# conftest.py
import pytest
import os
import shutil
from framework.api.http_client import HttpClient
from framework.ui.browser_adapter import BrowserAdapter
from framework.utils.logging_util import custom_logger as log
from framework.utils.email_util import send_email_report # <--- NEW IMPORT
from config.settings import get_base_url
# from allure_commons.types import AttachmentType
# import allure

# --- Pytest Hooks ---

# Register custom marks to avoid PytestUnknownMarkWarning and clear Allure results
def pytest_configure(config):
    config.addinivalue_line("markers", "api: mark tests as API tests")
    config.addinivalue_line("markers", "ui: mark tests as UI tests")
    config.addinivalue_line("markers", "data: mark tests as Data Quality/ETL tests")

    # Clear old Allure results before the run starts
    allure_results_dir = config.getoption("allure_report_dir", default="allure-results")
    if os.path.exists(allure_results_dir):
        log.info(f"Clearing old Allure results from: {allure_results_dir}")
        shutil.rmtree(allure_results_dir, ignore_errors=True) # ignore_errors for robustness

    # Ensure screenshots folder is clean
    screenshots_dir = "screenshots"
    if os.path.exists(screenshots_dir):
        log.info(f"Clearing old screenshots from: {screenshots_dir}")
        shutil.rmtree(screenshots_dir, ignore_errors=True)
    os.makedirs(screenshots_dir, exist_ok=True) # Recreate empty folder

# --- Pytest Hook to Send Email Report After All Tests ---
def pytest_sessionfinish(session, exitstatus):
    """Called after whole test run finishes, right before returning the exit status to the system."""
    log.info("--- Test Session Finished. Starting Email Report Generation ---")

    # You can customize when to send the email (e.g., only if exitstatus == 0 or 1)
    if exitstatus == 0:
        log.info("All tests passed. Sending report.")
    elif exitstatus == 1:
        log.warning("Some tests failed. Sending report.")

    # Call the email function
    send_email_report()

    log.info("--- Email Report Process Complete ---")

# --- Fixtures ---

@pytest.fixture(scope="session")
def logger():
    """Provides the custom logger instance for tests."""
    return log

@pytest.fixture(scope="session")
def api_client_base_url():
    return get_base_url("api")

@pytest.fixture(scope="session")
def ui_base_url():
    return get_base_url("ui")

# --- API Fixture ---
@pytest.fixture(scope="session")
def api_client(api_client_base_url, logger):
    """Provides the shared HttpClient adapter instance."""
    logger.info(f"API client initialized for base URL: {api_client_base_url}")
    return HttpClient(api_client_base_url)


# --- UI Fixture ---
@pytest.fixture(scope="function")
def browser(ui_base_url, request, logger):
    """
    Provides a Selenium BrowserAdapter instance, handles setup, and ensures teardown.
    """
    logger.info(f"Browser starting up. Navigating to: {ui_base_url}")
    adapter = BrowserAdapter(driver_type='chrome', headless=True)
    request.instance.browser = adapter

    yield adapter

    logger.info("Browser teardown complete.")
    adapter.quit()


# --- Pytest Hook for Screenshot on Failure ---
@pytest.hookimpl(hookwrapper=True)
def pytest_runtest_makereport(item, call):
    outcome = yield
    report = outcome.get_result()

    if report.when == 'call' and report.failed and hasattr(item, 'instance') and item.instance is not None:
        if hasattr(item.instance, 'browser') and item.instance.browser.driver is not None:
            browser_adapter = item.instance.browser

            # Screenshots directory is created/cleaned in pytest_configure hook
            screenshot_dir = "screenshots"

            file_name = f"{item.name}_failure.png"
            screenshot_path = os.path.join(screenshot_dir, file_name)

            try:
                browser_adapter.driver.save_screenshot(screenshot_path)
                log.error(f"FAILURE: Screenshot saved to {screenshot_path}")
            except Exception as e:
                log.error(f"ERROR: Could not save screenshot: {e}")

    setattr(item, "rep_" + report.when, report)
    return report
EOT

# 7. Populate Test Files
echo "Populating test cases..."

# API Test File (CRUD)
cat <<EOT > tests/api/test_user_crud.py
# tests/api/test_user_crud.py
import pytest

@pytest.fixture(scope="module")
def created_post_id(api_client):
    """Creates a post for shared CRUD operations (POST, PUT, DELETE)."""
    post_data = {"title": "Test Post Title", "body": "Test Post Body", "userId": 1}
    response = api_client.post("/posts", data=post_data)
    assert response.status_code == 201
    yield response.json().get('id')

@pytest.mark.api
def test_1_get_single_post_successful(api_client, logger):
    """GET: Verifies a known resource (Post ID 2) can be fetched."""
    logger.info("Attempting to fetch post ID 2.")
    response = api_client.get("/posts/2")
    logger.info(f"Response status: {response.status_code}")
    assert response.status_code == 200
    assert response.json().get('id') == 2
    assert 'title' in response.json()

@pytest.mark.api
def test_2_post_create_new_post(api_client, logger):
    """POST: Verifies post creation returns 201 and new ID."""
    new_data = {"title": "New Post Title", "body": "New Post Body", "userId": 1}
    response = api_client.post("/posts", data=new_data)
    logger.info(f"Created new post with ID: {response.json().get('id')}")
    assert response.status_code == 201
    assert 'id' in response.json()

@pytest.mark.api
def test_3_put_update_post_title(api_client, created_post_id):
    """PUT: Verifies updating a post's title."""
    updated_data = {"title": "Updated Post Title", "body": "Test Body", "userId": 1}
    response = api_client.put(f"/posts/{created_post_id}", data=updated_data)
    assert response.status_code == 200
    assert response.json().get('title') == 'Updated Post Title'

@pytest.mark.api
def test_4_delete_post(api_client, created_post_id):
    """DELETE: Verifies post deletion returns 200 OK (JSONPlaceholder standard)."""
    response = api_client.delete(f"/posts/{created_post_id}")
    assert response.status_code == 200
EOT

cat <<EOT > tests/api/test_001_login.py
# tests/api/test_001_login.py
import pytest
import os
import json

TOKEN_FILE = "auth_token.txt"


@pytest.mark.api
class TestLoginAPI:

    def test_1_post_login(self, api_client, logger):
        """
        Verify Login API returns success and saves auth_token.
        """

        logger.info("Running Login API Test")

        # --- Headers & Body ---
        headers = {
            "Content-Type": "application/json",
            "Token": os.getenv("TOKEN", "default_token_value")
        }

        body = {
            "username": os.getenv("USERNAME", "admin"),
            "password": os.getenv("PASSWORD", "admin123")
        }

        logger.info(f"Request body: {body}")

        # --- API Call ---
        response = api_client.post("/auth/api/v1/ad_user_login", data=body)

        logger.info(f"Status Code: {response.status_code}")
        logger.info(f"Response Text: {response.text}")

        response_json = response.json()
        logger.info(f"Parsed JSON: {response_json}")

        # --- Assertions ---
        assert response.status_code == 200, "Expected status code 200"
        assert response.headers.get("Content-Type") == "application/json"
        assert response_json.get("username") == body["username"]

        # --- Save Token ---
        auth_token = response_json.get("auth_token")
        assert auth_token, "auth_token not found in response!"

        with open(TOKEN_FILE, "w") as f:
            f.write(auth_token)

        logger.info(f"Saved AUTH TOKEN: {auth_token}")
EOT

cat <<EOT > tests/api/test_002_alert_count.py
# tests/api/test_002_alert_count.py
import pytest
import os


@pytest.mark.api
class TestAlertCountAPI:

    def test_1_get_alert_count(self, api_client, logger):
        """
        Verify Alert Count API returns success (200)
        """

        logger.info("Running Alert Count API Test")

        # --- Load Previously Saved Token ---
        token_file = "auth_token.txt"
        assert os.path.exists(token_file), "auth_token.txt not found. Run login test first."

        with open(token_file, "r") as f:
            auth_token = f.read().strip()

        logger.info(f"Loaded TOKEN: {auth_token}")

        # --- Headers ---
        headers = {
            "Authorization": f"Bearer {auth_token}",
            "Token": os.getenv("TOKEN", "default_token_value")
        }

        # --- API Call ---
        response = api_client.get("/api/v1/python/alerts_count", params=None)

        logger.info(f"Status Code: {response.status_code}")
        logger.info(f"Response Text: {response.text}")
        logger.info(f"Raw Content: {response.content}")

        response_json = response.json()
        logger.info(f"Parsed JSON: {response_json}")

        # --- Assertions ---
        assert response.status_code == 200
        assert response.headers.get("Content-Type") == "application/json"

EOT

cat <<EOT > tests/api/test_003_get_user.py
# tests/api/test_003_get_user.py
import pytest


@pytest.mark.api
class TestGetUserAPI:

    def test_1_verify_get_user(self, api_client, logger):
        """
        Verify GET /users/1 returns status 200
        """

        logger.info("Running Get User API Test")

        # --- API Call ---
        response = api_client.get("/api/users/1")

        logger.info(f"Status Code: {response.status_code}")
        logger.info(f"Response Text: {response.text}")

        # --- Assertions ---
        assert response.status_code == 200

EOT

# UI Test File (Success and Deliberate Failure)
cat <<EOT > tests/ui/test_website_navigation.py
# tests/ui/test_website_navigation.py
import pytest

@pytest.mark.ui
class TestUINavigator:

    def test_1_successful_google_navigation(self, browser, ui_base_url, logger):
        """Verifies simple navigation and title check."""
        browser.navigate(ui_base_url)
        logger.info(f"Navigated to {ui_base_url}. Page title is: {browser.get_title()}")
        assert "Google" in browser.get_title(), "Expected 'Google' in the page title."

    def test_2_search_for_framework_term(self, browser, ui_base_url, logger):
        """Performs a search action successfully."""
        browser.navigate(ui_base_url)
        logger.info("Searching for 'Unified Automation Framework'")
        search_input = browser.driver.find_element(browser.BY.NAME, "q")
        search_input.send_keys("Unified Automation Framework")
        search_input.submit()
        assert "Unified Automation Framework" in browser.get_title(), "Search results title is incorrect."

    def test_3_deliberate_failure_screenshot(self, browser, ui_base_url, logger):
        """
        Test designed to fail (tries to find a non-existent element) to trigger the screenshot hook.
        """
        browser.navigate(ui_base_url)
        logger.warning("Intentionally looking for a non-existent ID to trigger failure screenshot.")
        non_existent_id = "this_id_will_never_exist_to_trigger_screenshot"

        # This line will raise an exception and trigger the screenshot hook in conftest.py
        browser.driver.find_element(browser.BY.ID, non_existent_id)

        assert False, "This line is unreachable if the element is not found."
EOT

cat <<EOT > tests/ui/test_001_page_title.py
# tests/ui/test_001_page_title.py
import pytest


@pytest.mark.ui
class TestPageTitle:

    def test_1_verify_page_title(self, browser, ui_base_url, logger):
        """
        Opens the base URL and verifies page title.
        Equivalent to: Title Should Be    Example Domain
        """

        logger.info(f"Starting UI test on environment: {ui_base_url}")

        # Step 1: Navigate
        browser.navigate(ui_base_url)

        # Step 2: Verify Title
        expected_title = "Example Domain"
        actual_title = browser.get_title()

        logger.info(f"Expected title: {expected_title}")
        logger.info(f"Actual title: {actual_title}")

        assert expected_title in actual_title, "Page title does not match."

        logger.info("Page title verified successfully.")

EOT

cat <<EOT > framework/ui/login_page.py
# framework/ui/login_page.py
from selenium.webdriver.common.by import By


class LoginPage:

    def __init__(self, browser):
        self.browser = browser
        self.driver = browser.driver

        # Locators (adjust to your real app)
        self.username_input = (By.ID, "username")
        self.password_input = (By.ID, "password")
        self.login_button = (By.ID, "loginBtn")
        self.success_banner = (By.ID, "successMsg")
        self.error_banner = (By.ID, "errorMsg")

    def open(self, url):
        self.browser.navigate(url)

    def login(self, username, password):
        self.driver.find_element(*self.username_input).send_keys(username)
        self.driver.find_element(*self.password_input).send_keys(password)
        self.driver.find_element(*self.login_button).click()

    def is_login_successful(self):
        return self._is_displayed(self.success_banner)

    def is_login_error(self):
        return self._is_displayed(self.error_banner)

    def _is_displayed(self, locator):
        try:
            return self.driver.find_element(*locator).is_displayed()
        except:
            return False

EOT

cat <<EOT > tests/ui/test_002_login.py
# tests/ui/test_002_login.py
import pytest
from framework.ui.login_page import LoginPage


@pytest.mark.ui
class TestLoginFunctional:

    @pytest.fixture(autouse=True)
    def setup_page(self, browser, ui_base_url, logger):
        """
        Equivalent to Robot:
        Test Setup   Open Login Page
        """
        self.browser = browser
        self.logger = logger

        self.login_page = LoginPage(browser)
        self.login_page.open(ui_base_url)

    def test_1_valid_login_should_succeed(self, logger):
        """
        Robot:
        Login With Credentials    valid_user    correct_password
        Should See Successful Login
        """

        logger.info("Testing valid login...")

        self.login_page.login("valid_user", "correct_password")

        assert self.login_page.is_login_successful(), "Expected login to succeed."

        logger.info("Valid login successful.")

    def test_2_invalid_login_should_fail(self, logger):
        """
        Robot:
        Login With Credentials    invalid_user    wrong_password
        Should See Login Error
        """

        logger.info("Testing invalid login...")

        self.login_page.login("invalid_user", "wrong_password")

        assert self.login_page.is_login_error(), "Expected login error message."

        logger.info("Invalid login error displayed correctly.")

EOT

# Data Test File
cat <<EOT > tests/data/test_data_quality.py
# tests/data/test_data_quality.py
import pytest
from great_expectations.core import ExpectationValidationResult
from framework.data.data_adapter import DataAdapter
import great_expectations as ge

@pytest.fixture(scope="module")
def data_adapter(logger):
    """Provides a data adapter instance for the module."""
    logger.info("Initializing DataAdapter and database.")
    adapter = DataAdapter()
    yield adapter
    adapter.dispose()

@pytest.mark.data
def test_data_adapter_initializes_and_fetches(data_adapter, logger):
    """Verifies the adapter can connect and fetch data."""
    df = data_adapter.fetch_data('products')
    logger.info(f"Fetched {len(df)} rows from 'products' table.")
    assert not df.empty
    assert len(df) == 5
    assert 'product_id' in df.columns

@pytest.mark.data
def test_product_data_quality_expectations(data_adapter, logger):
    """Runs data validation using Great Expectations."""
    df = data_adapter.fetch_data('products')
    ge_df = ge.from_pandas(df)

    logger.info("Running Great Expectations validation suite.")
    validation_results = data_adapter.validate_data(ge_df)

    assert validation_results.success is True, \
        f"Data validation failed. Check results: {validation_results}"

    for result in validation_results.results:
        assert isinstance(result, ExpectationValidationResult)
        assert result.success is True, f"Failed expectation: {result.expectation_config.expectation_type}"

@pytest.mark.data
def test_data_expect_price_not_negative(data_adapter, logger):
    """Test a simple, individual expectation."""
    df = data_adapter.fetch_data('products')
    ge_df = ge.from_pandas(df)

    logger.info("Checking that product prices are non-negative.")
    result = ge_df.expect_column_values_to_be_between(column="price", min_value=0)

    assert result.success is True, "Product price cannot be negative."
EOT

echo "✅ Project '$PROJECT_DIR' scaffolded and fully featured successfully."
echo ""
echo "🔥 **ACTION REQUIRED: CONFIGURE EMAIL CREDENTIALS** 🔥"
echo "You must create or update the file: $PROJECT_DIR/config/environments/environment.yaml"
echo "--- Example environment.yaml ---"
echo "environments:"
echo "  dev:"
echo "    EMAIL_USER: \"your_sender_email@gmail.com\""
echo "    EMAIL_PASSWORD: \"your_app_password\" # Use an App Password for Gmail"
echo "    RECEIVER_EMAIL: \"recipient1@example.com, recipient2@example.com\""
echo "----------------------------------"
echo ""
echo "Next Steps:"
echo "1. cd $PROJECT_DIR"
echo "2. python3 -m venv venv"
echo "3. source venv/bin/activate"
echo "4. pip install -r requirements.txt"
echo "5. **Run tests:** pytest --alluredir=./allure-results"
echo "6. Check your email for the report (it runs after step 5 is complete!)"
echo "7. View Report: allure serve allure-results"

cd ..