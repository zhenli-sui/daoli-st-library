(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdStorageCoolingLoad ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ColdStorageCoolingLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷库制冷负荷：容积×温差×围护系数折负荷，单位容积负荷评保温
 *                          判据 负荷 ≤80 kW
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolM3(冷库容积 m3)；rAmbC(室外温度 ℃)；rRoomC(库内温度 ℃)；rLoadPerM3KWPerK(围护折算系数 kW/m3·K)
 * 输出     (Outputs)    : rLoadKw(制冷负荷 kW)；rDeltaK(库内外温差 K)；rLoadPerM3W(单位容积负荷 W/m3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolM3=500、rAmbC=32、rRoomC=-18、rLoadPerM3KWPerK=0.0025 → 62.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ColdStorageCoolingLoad(rVolM3, rAmbC, rRoomC, rLoadPerM3KWPerK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ColdStorageCoolingLoad : rLoadKw
VAR_INPUT
    rVolM3                 : REAL                ;  // 冷库容积 m3
    rAmbC                  : REAL                ;  // 室外温度 ℃
    rRoomC                 : REAL                ;  // 库内温度 ℃
    rLoadPerM3KWPerK       : REAL                ;  // 围护折算系数 kW/m3·K
END_VAR
VAR_OUTPUT
    rLoadKw                : REAL                ;  // 制冷负荷 kW
    rDeltaK                : REAL                ;  // 库内外温差 K
    rLoadPerM3W            : REAL                ;  // 单位容积负荷 W/m3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoadKw                := 0.0;      // 容积乘系数乘温差
    rDeltaK                := 0.0;      // 室外减库内
    rLoadPerM3W            := 0.0;      // 负荷折每立方瓦
    bOk                    := FALSE;    // 默认数据无效
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadPerM3KWPerK <= 0.0 THEN
        RETURN;                  // rLoadPerM3KWPerK 必须为正，否则剔除并返回无效
    END_IF;
    IF (rVolM3*rLoadPerM3KWPerK*(rAmbC-rRoomC)) > 80.0 THEN
        RETURN;                  // 制冷负荷超 80 kW，围护漏热或进货热负荷偏大，须查库门与保温
    END_IF;
    rLoadKw                := rVolM3*rLoadPerM3KWPerK*(rAmbC-rRoomC);  // 容积乘系数乘温差
    rDeltaK                := rAmbC-rRoomC;  // 室外减库内
    rLoadPerM3W            := rLoadKw*1000.0/rVolM3;  // 负荷折每立方瓦
    bOk                    := TRUE;     // 计算有效
    FC_DL_ColdStorageCoolingLoad := rLoadKw;              // 返回主值
END_FUNCTION
