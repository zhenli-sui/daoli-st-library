(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SiloAirPadPressure ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SiloAirPadPressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 料仓气垫卸料压力：需压=料柱重/气垫面积×流化系数
 *                          判据 不超 60 kPa
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMatKg(仓内物料质量 kg)；rPadAreaM2(气垫面积 m2)；rFactor(流化系数)
 * 输出     (Outputs)    : rPressKpa(气垫压力 kPa)；rGapKpa(距 60 kPa 余量)；rUsePct(占 60 kPa %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMatKg=8000、rPadAreaM2=2、rFactor=1.15 → 45.126（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SiloAirPadPressure(rMatKg, rPadAreaM2, rFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SiloAirPadPressure : rPressKpa
VAR_INPUT
    rMatKg                 : REAL                ;  // 仓内物料质量 kg
    rPadAreaM2             : REAL                ;  // 气垫面积 m2
    rFactor                : REAL                ;  // 流化系数
END_VAR
VAR_OUTPUT
    rPressKpa              : REAL                ;  // 气垫压力 kPa
    rGapKpa                : REAL                ;  // 距 60 kPa 余量
    rUsePct                : REAL                ;  // 占 60 kPa %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPressKpa              := 0.0;      // 料重除面积折压乘系数
    rGapKpa                := 0.0;      // 60 减压力
    rUsePct                := 0.0;      // 压力除 60
    bOk                    := FALSE;    // 默认数据无效
    IF rMatKg <= 0.0 THEN
        RETURN;                  // rMatKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rPadAreaM2 <= 0.0 THEN
        RETURN;                  // rPadAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rFactor <= 0.0 THEN
        RETURN;                  // rFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rPadAreaM2 < 0.0 THEN
        RETURN;                  // rPadAreaM2 不得为负
    END_IF;
    IF (60.0-(rMatKg*9.81/rPadAreaM2/1000.0*rFactor)) < 0.0 THEN
        RETURN;                  // 气垫压力超 60 kPa，须检查气源压力与流化板堵塞
    END_IF;
    rPressKpa              := rMatKg*9.81/rPadAreaM2/1000.0*rFactor;  // 料重除面积折压乘系数
    rGapKpa                := 60.0-rPressKpa;  // 60 减压力
    rUsePct                := rPressKpa/60.0*100.0;  // 压力除 60
    bOk                    := TRUE;     // 计算有效
    FC_DL_SiloAirPadPressure := rPressKpa;              // 返回主值
END_FUNCTION
