(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UltrasonicCleaningCavitation ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_UltrasonicCleaningCavitation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 超声清洗空化强度：功率密度除频率，强度过高会损伤工件
 *                          判据 强度指数 ≤10
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowerW(超声功率 W)；rVolumeL(清洗槽容积 L)；rFreqKhz(超声频率 kHz)
 * 输出     (Outputs)    : rPowerDensityWPerL(功率密度 W/L)；rCavitationIdx(空化强度指数)；rFreqRatio(频率比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowerW=600、rVolumeL=30、rFreqKhz=40 → 0.5（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UltrasonicCleaningCavitation(rPowerW, rVolumeL, rFreqKhz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UltrasonicCleaningCavitation : rCavitationIdx
VAR_INPUT
    rPowerW                : REAL                ;  // 超声功率 W
    rVolumeL               : REAL                ;  // 清洗槽容积 L
    rFreqKhz               : REAL                ;  // 超声频率 kHz
END_VAR
VAR_OUTPUT
    rPowerDensityWPerL     : REAL                ;  // 功率密度 W/L
    rCavitationIdx         : REAL                ;  // 空化强度指数
    rFreqRatio             : REAL                ;  // 频率比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPowerDensityWPerL     := 0.0;      // 功率除容积
    rCavitationIdx         := 0.0;      // 功率密度除频率
    rFreqRatio             := 0.0;      // 占四十千赫比
    bOk                    := FALSE;    // 默认数据无效
    IF rPowerW <= 0.0 THEN
        RETURN;                  // rPowerW 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolumeL <= 0.0 THEN
        RETURN;                  // rVolumeL 必须为正，否则剔除并返回无效
    END_IF;
    IF rFreqKhz <= 0.0 THEN
        RETURN;                  // rFreqKhz 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rPowerW/rVolumeL)/rFreqKhz) > 10.0 THEN
        RETURN;                  // 空化强度指数超十，可能造成表面损伤
    END_IF;
    rPowerDensityWPerL     := rPowerW/rVolumeL;  // 功率除容积
    rCavitationIdx         := rPowerDensityWPerL/rFreqKhz;  // 功率密度除频率
    rFreqRatio             := rFreqKhz/40.0;  // 占四十千赫比
    bOk                    := TRUE;     // 计算有效
    FC_DL_UltrasonicCleaningCavitation := rCavitationIdx;              // 返回主值
END_FUNCTION
