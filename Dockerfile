# ===== Stage 1: Build ứng dụng với Maven & JDK 21 =====
FROM maven:3.9-eclipse-temurin-21-alpine AS builder
WORKDIR /build

# Copy pom.xml trước để tận dụng cache dependency của Docker
COPY pom.xml .
RUN mvn dependency:go-offline -B

# Copy mã nguồn và đóng gói thành executable WAR (bắt buộc dùng WAR để chạy JSP)
COPY src ./src
RUN mvn clean package -DskipTests -B

# ===== Stage 2: Runtime siêu nhẹ chỉ dùng JRE 21 =====
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app

# Tạo thư mục lưu file H2 database
RUN mkdir -p /app/data

# Copy file WAR đã build từ Stage 1
COPY --from=builder /build/target/*.war /app/app.war

# Giới hạn RAM JVM tối đa 256MB
ENV JAVA_OPTS="-Xms128m -Xmx256m"
ENV SERVER_PORT=8080

EXPOSE 8080

ENTRYPOINT ["sh", "-c", "java $JAVA_OPTS -jar /app/app.war"]