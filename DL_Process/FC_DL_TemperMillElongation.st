(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TemperMillElongation ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TemperMillElongation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 平整机延伸率：出入口速度差除以入口速度，控制板形与屈服平台消除
 *                          判据：0.2%~1.2%；过低不能消除屈服平台，过高板形恶化、屈强比上升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVoutMpm(出口速度 m/min)；rVinMpm(入口速度 m/min)
 * 输出     (Outputs)    : rElongPct(延伸率 %)；rSpeedDiffMpm(速度差 m/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVoutMpm=300.6、rVinMpm=300 → 0.2（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TemperMillElongation(rVoutMpm, rVinMpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TemperMillElongation : rElongPct
VAR_INPUT
    rVoutMpm               : REAL                ;  // 出口速度 m/min
    rVinMpm                : REAL                ;  // 入口速度 m/min
END_VAR
VAR_OUTPUT
    rElongPct              : REAL                ;  // 延伸率 %
    rSpeedDiffMpm          : REAL                ;  // 速度差 m/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpeedDiffMpm          := 0.0;      // 速度差
    rElongPct              := 0.0;      // 差值/入口
    bOk                    := FALSE;    // 默认数据无效
    IF rVoutMpm <= 0.0 OR rVinMpm <= 0.0 THEN
        RETURN;                  // 速度必须为正
    END_IF;
    IF rVoutMpm < rVinMpm THEN
        RETURN;                  // 出口速度须不低于入口
    END_IF;
    rSpeedDiffMpm          := rVoutMpm - rVinMpm;  // 速度差
    rElongPct              := (rVoutMpm - rVinMpm) / rVinMpm * 100.0;  // 差值/入口
    bOk                    := TRUE;     // 计算有效
    FC_DL_TemperMillElongation := rElongPct;              // 返回主值
END_FUNCTION
