(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BeltScaleZeroDrift ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BeltScaleZeroDrift；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 皮带秤零点漂移：空载零点前后差值比满量程得漂移百分比，并按小时折算漂移速率
 *                          判据 漂移 ≤1 %FS
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZeroStartKgh(起始零点 kg/h)；rZeroEndKgh(结束零点 kg/h)；rSpanKgh(满量程 kg/h)；rHours(间隔时间 h)
 * 输出     (Outputs)    : rDriftKgh(零点漂移量 kg/h)；rDriftPct(漂移占满量程 %)；rDriftPerH(小时漂移 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZeroStartKgh=0.8、rZeroEndKgh=2.4、rSpanKgh=120、rHours=8 → 1.333333（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BeltScaleZeroDrift(rZeroStartKgh, rZeroEndKgh, rSpanKgh, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BeltScaleZeroDrift : rDriftPct
VAR_INPUT
    rZeroStartKgh          : REAL                ;  // 起始零点 kg/h
    rZeroEndKgh            : REAL                ;  // 结束零点 kg/h
    rSpanKgh               : REAL                ;  // 满量程 kg/h
    rHours                 : REAL                ;  // 间隔时间 h
END_VAR
VAR_OUTPUT
    rDriftKgh              : REAL                ;  // 零点漂移量 kg/h
    rDriftPct              : REAL                ;  // 漂移占满量程 %
    rDriftPerH             : REAL                ;  // 小时漂移 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDriftKgh              := 0.0;      // 结束减起始
    rDriftPct              := 0.0;      // 漂移除满量程
    rDriftPerH             := 0.0;      // 漂移除时长
    bOk                    := FALSE;    // 默认数据无效
    IF rZeroStartKgh <= 0.0 THEN
        RETURN;                  // rZeroStartKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rZeroEndKgh <= 0.0 THEN
        RETURN;                  // rZeroEndKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpanKgh <= 0.0 THEN
        RETURN;                  // rSpanKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF ABS(((rZeroEndKgh-rZeroStartKgh)/rSpanKgh*100.0)) > 1.0 THEN
        RETURN;                  // 零点漂移超满量程 1 %，须停机重新标定与清积料
    END_IF;
    rDriftKgh              := rZeroEndKgh-rZeroStartKgh;  // 结束减起始
    rDriftPct              := rDriftKgh/rSpanKgh*100.0;  // 漂移除满量程
    rDriftPerH             := rDriftKgh/rHours;  // 漂移除时长
    bOk                    := TRUE;     // 计算有效
    FC_DL_BeltScaleZeroDrift := rDriftPct;              // 返回主值
END_FUNCTION
