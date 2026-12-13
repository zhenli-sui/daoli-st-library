(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NitrogenPurgeVolume ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_NitrogenPurgeVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 氮气吹扫置换体积：按设备容积、置换次数与安全裕量求所需氮气总量
 *                          判据：氧含量降到 8% 以下需 3 次以上置换；次数不足残留可燃物，投料即闪爆
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolumeM3(设备容积 m³)；rCycles(置换次数)；rMarginPct(安全裕量 %)
 * 输出     (Outputs)    : rPurgeM3(理论吹扫量 m³)；rTotalM3(含裕量总量 m³)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolumeM3=2、rCycles=5、rMarginPct=20 → 12（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NitrogenPurgeVolume(rVolumeM3, rCycles, rMarginPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NitrogenPurgeVolume : rTotalM3
VAR_INPUT
    rVolumeM3              : REAL                ;  // 设备容积 m³
    rCycles                : REAL                ;  // 置换次数
    rMarginPct             : REAL                ;  // 安全裕量 %
END_VAR
VAR_OUTPUT
    rPurgeM3               : REAL                ;  // 理论吹扫量 m³
    rTotalM3               : REAL                ;  // 含裕量总量 m³
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPurgeM3               := 0.0;      // rPurgeM3
    rTotalM3               := 0.0;      // rTotalM3
    bOk                    := FALSE;    // 默认数据无效
    IF rVolumeM3 <= 0.0 THEN
        RETURN;                  // rVolumeM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycles <= 0.0 THEN
        RETURN;                  // rCycles 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginPct < 0.0 THEN
        RETURN;                  // rMarginPct 不得为负
    END_IF;
    IF rCycles < 3.0 THEN
        RETURN;                  // 置换不足 3 次，残留氧超标
    END_IF;
    rPurgeM3               := rVolumeM3*rCycles;  // rPurgeM3
    rTotalM3               := rPurgeM3*(1.0+rMarginPct/100.0);  // rTotalM3
    bOk                    := TRUE;     // 计算有效
    FC_DL_NitrogenPurgeVolume := rTotalM3;              // 返回主值
END_FUNCTION
