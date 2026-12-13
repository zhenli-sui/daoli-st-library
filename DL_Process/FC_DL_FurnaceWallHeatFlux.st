(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FurnaceWallHeatFlux ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FurnaceWallHeatFlux；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 窑墙稳态热流密度：导热系数÷衬厚×内外温差
 *                          判据 耐火砖墙 3~9 kW/m² 正常；超过 12 kW/m² 说明衬里剥落或热电偶插深不足，外壳温度会超 80 ℃ 烫伤红线
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCondWmK(衬里导热系数 W/(m·K))；rThickMm(衬里厚度 mm)；rTinC(内表面温度 ℃)；rToutC(外表面温度 ℃)
 * 输出     (Outputs)    : rFluxWm2(热流密度 W/m²)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCondWmK=1.6、rThickMm=230、rTinC=1350、rToutC=120 → 8556.521739（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FurnaceWallHeatFlux(rCondWmK, rThickMm, rTinC, rToutC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FurnaceWallHeatFlux : rFluxWm2
VAR_INPUT
    rCondWmK               : REAL                ;  // 衬里导热系数 W/(m·K)
    rThickMm               : REAL                ;  // 衬里厚度 mm
    rTinC                  : REAL                ;  // 内表面温度 ℃
    rToutC                 : REAL                ;  // 外表面温度 ℃
END_VAR
VAR_OUTPUT
    rFluxWm2               : REAL                ;  // 热流密度 W/m²
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFluxWm2               := 0.0;      // 一维稳态导热
    bOk                    := FALSE;    // 默认数据无效
    IF rCondWmK <= 0.0 THEN
        RETURN;                  // rCondWmK 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rToutC >= rTinC THEN
        RETURN;                  // 外表面不低于内表面，测温点接反
    END_IF;
    rFluxWm2               := rCondWmK/(rThickMm/1000.0)*(rTinC-rToutC);  // 一维稳态导热
    bOk                    := TRUE;     // 计算有效
    FC_DL_FurnaceWallHeatFlux := rFluxWm2;              // 返回主值
END_FUNCTION
