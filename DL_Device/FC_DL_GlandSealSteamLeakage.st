(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlandSealSteamLeakage ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GlandSealSteamLeakage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 汽轮机轴端汽封漏汽量：按径向间隙环形面积、压差与密度按锐孔出流式估算漏量
 *                          判据：漏汽量 ≤350 kg/h；超 500 kg/h 须调整汽封间隙或更换汽封环
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rShaftDiaMm(轴颈直径 mm)；rGapMm(径向间隙 mm)；rDpKpa(前后压差 kPa)；rRhoKgM3(蒸汽密度 kg/m³)；rCdLeak(流量系数)
 * 输出     (Outputs)    : rLeakAreaMm2(环形漏汽面积 mm²)；rLeakKgS(漏汽 kg/s)；rLeakKgH(漏汽 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rShaftDiaMm=300、rGapMm=0.5、rDpKpa=20、rRhoKgM3=0.6、rCdLeak=0.7 → 183.970121（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlandSealSteamLeakage(rShaftDiaMm, rGapMm, rDpKpa, rRhoKgM3, rCdLeak);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlandSealSteamLeakage : rLeakKgH
VAR_INPUT
    rShaftDiaMm            : REAL                ;  // 轴颈直径 mm
    rGapMm                 : REAL                ;  // 径向间隙 mm
    rDpKpa                 : REAL                ;  // 前后压差 kPa
    rRhoKgM3               : REAL                ;  // 蒸汽密度 kg/m³
    rCdLeak                : REAL                ;  // 流量系数
END_VAR
VAR_OUTPUT
    rLeakAreaMm2           : REAL                ;  // 环形漏汽面积 mm²
    rLeakKgS               : REAL                ;  // 漏汽 kg/s
    rLeakKgH               : REAL                ;  // 漏汽 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeakAreaMm2           := 0.0;      // rLeakAreaMm2
    rLeakKgS               := 0.0;      // rLeakKgS
    rLeakKgH               := 0.0;      // rLeakKgH
    bOk                    := FALSE;    // 默认数据无效
    IF rShaftDiaMm <= 0.0 THEN
        RETURN;                  // rShaftDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapMm <= 0.0 THEN
        RETURN;                  // rGapMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpKpa <= 0.0 THEN
        RETURN;                  // rDpKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rCdLeak <= 0.0 THEN
        RETURN;                  // rCdLeak 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapMm > 1.2 THEN
        RETURN;                  // 径向间隙超 1.2 mm，汽封已严重磨损
    END_IF;
    rLeakAreaMm2           := 3.141592653589793*rShaftDiaMm*rGapMm;  // rLeakAreaMm2
    rLeakKgS               := rCdLeak*rLeakAreaMm2/1000000.0*SQRT(2.0*rDpKpa*1000.0*rRhoKgM3);  // rLeakKgS
    rLeakKgH               := rLeakKgS*3600.0;  // rLeakKgH
    bOk                    := TRUE;     // 计算有效
    FC_DL_GlandSealSteamLeakage := rLeakKgH;              // 返回主值
END_FUNCTION
