# Contributing to LiveKit Voice Agent

Thank you for your interest in contributing to the LiveKit Voice Agent project! This document provides guidelines and information for contributors.

## Table of Contents

- [Code of Conduct](#code-of-conduct)
- [Getting Started](#getting-started)
- [Development Setup](#development-setup)
- [Contributing Guidelines](#contributing-guidelines)
- [Pull Request Process](#pull-request-process)
- [Code Style](#code-style)
- [Testing](#testing)
- [Documentation](#documentation)
- [Issue Reporting](#issue-reporting)
- [Feature Requests](#feature-requests)

## Code of Conduct

This project follows the [Contributor Covenant Code of Conduct](CODE_OF_CONDUCT.md). By participating, you are expected to uphold this code.

## Getting Started

1. **Fork the repository** on GitHub
2. **Clone your fork** locally:
   ```bash
   git clone https://github.com/your-username/Livekit-Voice-Agent.git
   cd Livekit-Voice-Agent
   ```
3. **Set up the development environment**:
   ```bash
   make setup
   # or
   ./scripts/setup.sh
   ```
4. **Create a new branch** for your feature:
   ```bash
   git checkout -b feature/your-feature-name
   ```

## Development Setup

### Prerequisites

- **Node.js** 18+ and npm/pnpm
- **Python** 3.8+
- **Git** for version control
- **Docker** (optional, for containerized development)

### Quick Start

```bash
# Install dependencies
make install

# Start development servers
make dev

# Run tests
make test

# Run linting
make lint
```

### Environment Configuration

1. Copy the environment template:
   ```bash
   cp .env.example .env
   ```

2. Update `.env` with your credentials:
   ```env
   LIVEKIT_URL=wss://your-livekit-server.com
   LIVEKIT_API_KEY=your-api-key
   LIVEKIT_API_SECRET=your-api-secret
   OPENAI_API_KEY=your-openai-key
   ```

## Contributing Guidelines

### Types of Contributions

We welcome several types of contributions:

- **Bug fixes**: Fix existing issues
- **New features**: Add new functionality
- **Documentation**: Improve or add documentation
- **Tests**: Add or improve test coverage
- **Performance**: Optimize existing code
- **Refactoring**: Improve code structure without changing functionality

### Before You Start

1. **Check existing issues** to see if your contribution is already being worked on
2. **Create an issue** for significant changes to discuss the approach
3. **Read the documentation** to understand the project structure
4. **Run the test suite** to ensure everything is working

### Development Workflow

1. **Create a feature branch**:
   ```bash
   git checkout -b feature/your-feature-name
   ```

2. **Make your changes** following the code style guidelines

3. **Write tests** for your changes:
   ```bash
   make test
   ```

4. **Run linting and formatting**:
   ```bash
   make lint
   make format
   ```

5. **Commit your changes** with a clear commit message:
   ```bash
   git commit -m "feat: add new voice recognition feature"
   ```

6. **Push to your fork**:
   ```bash
   git push origin feature/your-feature-name
   ```

7. **Create a Pull Request** on GitHub

## Pull Request Process

### Before Submitting

- [ ] **Tests pass**: All tests must pass
- [ ] **Linting passes**: Code must pass all linting checks
- [ ] **Documentation updated**: Update relevant documentation
- [ ] **Commit messages**: Use conventional commit format
- [ ] **Single responsibility**: Each PR should focus on one feature/fix

### PR Template

When creating a pull request, please include:

```markdown
## Description
Brief description of the changes

## Type of Change
- [ ] Bug fix
- [ ] New feature
- [ ] Breaking change
- [ ] Documentation update

## Testing
- [ ] Tests pass locally
- [ ] New tests added for new functionality
- [ ] Manual testing completed

## Checklist
- [ ] Code follows style guidelines
- [ ] Self-review completed
- [ ] Documentation updated
- [ ] No breaking changes (or clearly documented)
```

### Review Process

1. **Automated checks** must pass (CI/CD pipeline)
2. **Code review** by maintainers
3. **Testing** in staging environment
4. **Approval** from at least one maintainer
5. **Merge** to main branch

## Code Style

### Python

- Follow [PEP 8](https://pep8.org/) style guide
- Use [Black](https://black.readthedocs.io/) for formatting
- Use [flake8](https://flake8.pycqa.org/) for linting
- Use [mypy](https://mypy.readthedocs.io/) for type checking

```python
# Good
def process_audio_data(audio_data: bytes, sample_rate: int) -> str:
    """Process audio data and return transcription."""
    if not audio_data:
        raise ValueError("Audio data cannot be empty")
    
    # Process the audio
    result = transcribe_audio(audio_data, sample_rate)
    return result

# Bad
def process_audio_data(audio_data, sample_rate):
    if not audio_data:
        raise ValueError("Audio data cannot be empty")
    result = transcribe_audio(audio_data, sample_rate)
    return result
```

### TypeScript/JavaScript

- Follow [Prettier](https://prettier.io/) formatting
- Use [ESLint](https://eslint.org/) for linting
- Use TypeScript for type safety
- Follow React best practices

```typescript
// Good
interface VoiceSession {
  id: string;
  participantName: string;
  status: 'active' | 'inactive' | 'ended';
  createdAt: Date;
}

const VoiceAgent: React.FC<VoiceAgentProps> = ({ 
  onSessionStart, 
  onSessionEnd 
}) => {
  const [session, setSession] = useState<VoiceSession | null>(null);
  
  const handleStartSession = useCallback(async () => {
    try {
      const newSession = await startVoiceSession();
      setSession(newSession);
      onSessionStart?.(newSession);
    } catch (error) {
      console.error('Failed to start session:', error);
    }
  }, [onSessionStart]);

  return (
    <div className="voice-agent">
      {/* Component JSX */}
    </div>
  );
};

// Bad
const VoiceAgent = ({ onSessionStart, onSessionEnd }) => {
  const [session, setSession] = useState(null);
  
  const handleStartSession = async () => {
    const newSession = await startVoiceSession();
    setSession(newSession);
    onSessionStart(newSession);
  };

  return <div className="voice-agent">{/* JSX */}</div>;
};
```

### Commit Messages

Use [Conventional Commits](https://www.conventionalcommits.org/) format:

```
type(scope): description

[optional body]

[optional footer]
```

**Types:**
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `style`: Code style changes (formatting, etc.)
- `refactor`: Code refactoring
- `test`: Adding or updating tests
- `chore`: Maintenance tasks

**Examples:**
```
feat(voice): add real-time transcription support
fix(api): resolve session timeout issue
docs(readme): update installation instructions
test(agent): add unit tests for voice processing
```

## Testing

### Writing Tests

- **Unit tests**: Test individual functions and components
- **Integration tests**: Test component interactions
- **E2E tests**: Test complete user workflows

### Python Tests

```python
import pytest
from unittest.mock import Mock, patch
from server import VoiceAgent

class TestVoiceAgent:
    @pytest.fixture
    def voice_agent(self):
        return VoiceAgent()
    
    @pytest.mark.asyncio
    async def test_process_audio(self, voice_agent):
        """Test audio processing functionality."""
        mock_audio_data = b"fake_audio_data"
        
        with patch.object(voice_agent, 'transcribe_audio') as mock_transcribe:
            mock_transcribe.return_value = "Hello, world!"
            
            result = await voice_agent.process_audio(mock_audio_data)
            
            assert result == "Hello, world!"
            mock_transcribe.assert_called_once_with(mock_audio_data)
```

### Frontend Tests

```typescript
import { render, screen, fireEvent } from '@testing-library/react';
import { VoiceAgent } from '../VoiceAgent';

describe('VoiceAgent', () => {
  it('should start voice session when button is clicked', async () => {
    const mockOnSessionStart = jest.fn();
    
    render(<VoiceAgent onSessionStart={mockOnSessionStart} />);
    
    const startButton = screen.getByRole('button', { name: /start/i });
    fireEvent.click(startButton);
    
    expect(mockOnSessionStart).toHaveBeenCalled();
  });
});
```

### Running Tests

```bash
# Run all tests
make test

# Run specific test suites
make test-backend
make test-frontend

# Run with coverage
make test-coverage
```

## Documentation

### Code Documentation

- **Docstrings**: Use Google-style docstrings for Python
- **JSDoc**: Use JSDoc for TypeScript/JavaScript
- **Comments**: Explain complex logic and business rules

```python
def transcribe_audio(audio_data: bytes, sample_rate: int) -> str:
    """Transcribe audio data to text using speech recognition.
    
    Args:
        audio_data: Raw audio data in bytes
        sample_rate: Sample rate of the audio data
        
    Returns:
        Transcribed text from the audio
        
    Raises:
        ValueError: If audio_data is empty or invalid
        TranscriptionError: If transcription fails
        
    Example:
        >>> audio_data = b"fake_audio_data"
        >>> text = transcribe_audio(audio_data, 16000)
        >>> print(text)
        "Hello, world!"
    """
    if not audio_data:
        raise ValueError("Audio data cannot be empty")
    
    # Implementation here
    pass
```

### API Documentation

- Update API documentation for new endpoints
- Include request/response examples
- Document error codes and handling

### README Updates

- Update installation instructions
- Add new features to the features list
- Update configuration examples

## Issue Reporting

### Bug Reports

When reporting bugs, please include:

1. **Clear description** of the issue
2. **Steps to reproduce** the problem
3. **Expected behavior** vs actual behavior
4. **Environment details** (OS, browser, versions)
5. **Screenshots** or error messages
6. **Logs** if applicable

### Bug Report Template

```markdown
## Bug Description
Brief description of the bug

## Steps to Reproduce
1. Go to '...'
2. Click on '....'
3. Scroll down to '....'
4. See error

## Expected Behavior
What you expected to happen

## Actual Behavior
What actually happened

## Environment
- OS: [e.g., macOS 12.0]
- Browser: [e.g., Chrome 95.0]
- Node.js version: [e.g., 18.0.0]
- Python version: [e.g., 3.9.0]

## Additional Context
Any other context about the problem
```

## Feature Requests

### Feature Request Template

```markdown
## Feature Description
Brief description of the feature

## Use Case
Why is this feature needed?

## Proposed Solution
How should this feature work?

## Alternatives Considered
What other solutions have you considered?

## Additional Context
Any other context or screenshots
```

## Community

### Getting Help

- **GitHub Discussions**: For questions and general discussion
- **GitHub Issues**: For bug reports and feature requests
- **Discord**: For real-time chat (if available)

### Code Review

- Be respectful and constructive
- Focus on the code, not the person
- Provide specific feedback
- Suggest improvements
- Ask questions if something is unclear

## Recognition

Contributors will be recognized in:
- **README.md**: Listed as contributors
- **CHANGELOG.md**: Mentioned in release notes
- **GitHub**: Listed in the contributors section

## License

By contributing to this project, you agree that your contributions will be licensed under the same license as the project (MIT License).

## Questions?

If you have any questions about contributing, please:
1. Check the existing documentation
2. Search existing issues and discussions
3. Create a new issue with the "question" label
4. Reach out to maintainers

Thank you for contributing to the LiveKit Voice Agent project! 🎙️
