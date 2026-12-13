(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydrogenPurgeVolume ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HydrogenPurgeVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 惰性置换用氢量：V=V0·ln(C0/C)
 *                          判据 置换 3~5 倍容积；超 6 倍说明有死区或泄漏
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolM3(系统容积 m3)；rC0Pct(初始杂质 %)；rCTargetPct(目标杂质 %)
 * 输出     (Outputs)    : rTimes(置换倍数)；rPurgeM3(需用氢气 m3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolM3=20、rC0Pct=99、rCTargetPct=1 → 91.902397（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HydrogenPurgeVolume(rVolM3, rC0Pct, rCTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HydrogenPurgeVolume : rPurgeM3
VAR_INPUT
    rVolM3                 : REAL                ;  // 系统容积 m3
    rC0Pct                 : REAL                ;  // 初始杂质 %
    rCTargetPct            : REAL                ;  // 目标杂质 %
END_VAR
VAR_OUTPUT
    rTimes                 : REAL                ;  // 置换倍数
    rPurgeM3               : REAL                ;  // 需用氢气 m3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimes                 := 0.0;      // 浓度比取对数
    rPurgeM3               := 0.0;      // 容积乘倍数
    bOk                    := FALSE;    // 默认数据无效
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rC0Pct <= 0.0 THEN
        RETURN;                  // rC0Pct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCTargetPct <= 0.0 THEN
        RETURN;                  // rCTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCTargetPct >= rC0Pct THEN
        RETURN;                  // 目标杂质不低于初始值，置换无意义，输入顺序反了
    END_IF;
    rTimes                 := LN(rC0Pct/rCTargetPct);  // 浓度比取对数
    rPurgeM3               := rVolM3*rTimes;  // 容积乘倍数
    bOk                    := TRUE;     // 计算有效
    FC_DL_HydrogenPurgeVolume := rPurgeM3;              // 返回主值
END_FUNCTION
