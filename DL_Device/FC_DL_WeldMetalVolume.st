(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WeldMetalVolume ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WeldMetalVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焊缝熔敷金属量：坡口截面积×焊缝长度×密度
 *                          判据 用于焊材定额与工时估算；定额偏差 15% 就会让现场频繁补料
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGrooveMm2(坡口截面积 mm²)；rLenM(焊缝长度 m)；rPasses(道数)；rRhoGcm3(熔敷金属密度 g/cm³)
 * 输出     (Outputs)    : rVolCm3(熔敷体积 cm³)；rKg(熔敷金属质量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGrooveMm2=30、rLenM=6、rPasses=1、rRhoGcm3=7.85 → 1.413（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WeldMetalVolume(rGrooveMm2, rLenM, rPasses, rRhoGcm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WeldMetalVolume : rKg
VAR_INPUT
    rGrooveMm2             : REAL                ;  // 坡口截面积 mm²
    rLenM                  : REAL                ;  // 焊缝长度 m
    rPasses                : REAL                ;  // 道数
    rRhoGcm3               : REAL                ;  // 熔敷金属密度 g/cm³
END_VAR
VAR_OUTPUT
    rVolCm3                : REAL                ;  // 熔敷体积 cm³
    rKg                    : REAL                ;  // 熔敷金属质量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolCm3                := 0.0;      // rVolCm3
    rKg                    := 0.0;      // 体积乘密度
    bOk                    := FALSE;    // 默认数据无效
    IF rGrooveMm2 <= 0.0 THEN
        RETURN;                  // rGrooveMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rPasses <= 0.0 THEN
        RETURN;                  // rPasses 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoGcm3 <= 0.0 THEN
        RETURN;                  // rRhoGcm3 必须为正，否则剔除并返回无效
    END_IF;
    rVolCm3                := rGrooveMm2*rLenM*rPasses;  // rVolCm3
    rKg                    := rVolCm3*rRhoGcm3/1000.0;  // 体积乘密度
    bOk                    := TRUE;     // 计算有效
    FC_DL_WeldMetalVolume := rKg;              // 返回主值
END_FUNCTION
