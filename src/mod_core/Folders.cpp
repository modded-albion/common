/******************************************************************************
 * Copyright (c) 2026 Masters of Albion Reforged developers
 *****************************************************************************/

#include <cwctype>

#include <algorithm>
#include <string>
#include <system_error>

#include <mod_core/Folders.h>

namespace moa_mod
{

namespace
{
[[nodiscard]] wchar_t FoldCase(wchar_t c)
{
	return c == L'\\' ? L'/' : static_cast<wchar_t>(std::towlower(static_cast<wint_t>(c)));
}

/// True if a parent of `path` (or `path` itself) is the same folder on the disk as `folder`. The names can be
/// different: Wine shows one folder on more than one drive, and a link gives a folder a second name.
[[nodiscard]] bool HasSameFolderAbove(const std::filesystem::path& path, const std::filesystem::path& folder)
{
	std::error_code error;
	if (!std::filesystem::is_directory(folder, error))
	{
		return false;
	}
	auto current = path.lexically_normal();
	while (!current.empty())
	{
		std::error_code compareError;
		if (std::filesystem::equivalent(current, folder, compareError) && !compareError)
		{
			return true;
		}
		const auto parent = current.parent_path();
		if (parent == current)
		{
			break;
		}
		current = parent;
	}
	return false;
}
} // namespace

bool IsInsideFolder(const std::filesystem::path& path, const std::filesystem::path& folder)
{
	auto normalised = [](const std::filesystem::path& value) {
		auto text = value.lexically_normal().wstring();
		std::ranges::transform(text, text.begin(), FoldCase);
		while (text.size() > 1 && text.back() == L'/')
		{
			text.pop_back();
		}
		return text;
	};
	const auto inner = normalised(path);
	const auto outer = normalised(folder);
	if (outer.empty())
	{
		return false;
	}
	if (inner.starts_with(outer) && (inner.size() == outer.size() || inner[outer.size()] == L'/' || outer.back() == L'/'))
	{
		return true;
	}
	return HasSameFolderAbove(path, folder);
}

} // namespace moa_mod
