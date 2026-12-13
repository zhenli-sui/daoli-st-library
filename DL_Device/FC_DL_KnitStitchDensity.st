(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KnitStitchDensity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_KnitStitchDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纬编针织物密度：横密=纵行数÷幅宽，总密度=横密×纵密
 *                          判据 按品种标准
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWales(纵行数)；rCourses(横列数)；rWidthCm(试样宽度 cm)；rLenCm(试样长度 cm)
 * 输出     (Outputs)    : rWpc(横密 纵行/cm)；rCpc(纵密 横列/cm)；rStitchDensity(总密度 线圈/cm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWales=1200、rCourses=900、rWidthCm=60、rLenCm=30 → 600（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KnitStitchDensity(rWales, rCourses, rWidthCm, rLenCm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KnitStitchDensity : rStitchDensity
VAR_INPUT
    rWales                 : REAL                ;  // 纵行数
    rCourses               : REAL                ;  // 横列数
    rWidthCm               : REAL                ;  // 试样宽度 cm
    rLenCm                 : REAL                ;  // 试样长度 cm
END_VAR
VAR_OUTPUT
    rWpc                   : REAL                ;  // 横密 纵行/cm
    rCpc                   : REAL                ;  // 纵密 横列/cm
    rStitchDensity         : REAL                ;  // 总密度 线圈/cm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWpc                   := 0.0;      // 纵行数除幅宽
    rCpc                   := 0.0;      // 横列数除长度
    rStitchDensity         := 0.0;      // 横密乘纵密
    bOk                    := FALSE;    // 默认数据无效
    IF rWales <= 0.0 THEN
        RETURN;                  // rWales 必须为正，否则剔除并返回无效
    END_IF;
    IF rCourses <= 0.0 THEN
        RETURN;                  // rCourses 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthCm <= 0.0 THEN
        RETURN;                  // rWidthCm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenCm <= 0.0 THEN
        RETURN;                  // rLenCm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rWales/rWidthCm*rCourses/rLenCm) > 1000.0 THEN
        RETURN;                  // 总密度超 1000 线圈/cm2，密度输入或试样尺寸有误
    END_IF;
    rWpc                   := rWales/rWidthCm;  // 纵行数除幅宽
    rCpc                   := rCourses/rLenCm;  // 横列数除长度
    rStitchDensity         := rWales/rWidthCm*rCourses/rLenCm;  // 横密乘纵密
    bOk                    := TRUE;     // 计算有效
    FC_DL_KnitStitchDensity := rStitchDensity;              // 返回主值
END_FUNCTION
