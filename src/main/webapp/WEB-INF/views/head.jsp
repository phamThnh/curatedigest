<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>
        <c:choose>
            <c:when test = "${not empty param.pageTitle}"><c:out value="${param.pageTitle}"/></c:when>
            <c:when test = "${not empty pageTitle}"><c:out value="${pageTitle}"/></c:when>
            <c:otherwise>Curate Diggest</c:otherwise>
        </c:choose>
    </title>
    <!-- Google Fonts: Inter -->
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">

    <!-- Tailwind CSS CDN -->
    <script src="https://cdn.tailwindcss.com"></script>
    <script>
        tailwind.config = {
            theme: {
                extend: {
                    fontFamily: {
                        sans: ['Inter', 'ui-sans-serif', 'system-ui', '-apple-system', 'sans-serif']
                    }
                }
            }
        };
    </script>
    <!--Custom CSS-->
    <link rel="stylesheet" href="${pageContext.request.contextPath}/resources/css/custom.css">
</head>

