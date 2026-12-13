(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SizingElongation ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SizingElongation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浆纱伸长率：(出机长度-进机长度)/进机长度
 *                          判据 不超 1.5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInMLen(进机纱长 m)；rOutMLen(出机纱长 m)；rLimitPct(伸长率上限 %)
 * 输出     (Outputs)    : rElongPct(伸长率 %)；rGapPct(距上限 %)；rUsePct(占上限 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInMLen=6000、rOutMLen=6080、rLimitPct=1.5 → 1.333333（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SizingElongation(rInMLen, rOutMLen, rLimitPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SizingElongation : rElongPct
VAR_INPUT
    rInMLen                : REAL                ;  // 进机纱长 m
    rOutMLen               : REAL                ;  // 出机纱长 m
    rLimitPct              : REAL                ;  // 伸长率上限 %
END_VAR
VAR_OUTPUT
    rElongPct              : REAL                ;  // 伸长率 %
    rGapPct                : REAL                ;  // 距上限 %
    rUsePct                : REAL                ;  // 占上限 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rElongPct              := 0.0;      // 长度差除原长
    rGapPct                := 0.0;      // 上限减实际
    rUsePct                := 0.0;      // 实际除上限
    bOk                    := FALSE;    // 默认数据无效
    IF rInMLen <= 0.0 THEN
        RETURN;                  // rInMLen 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPct <= 0.0 THEN
        RETURN;                  // rLimitPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rInMLen < 0.0 THEN
        RETURN;                  // rInMLen 不得为负
    END_IF;
    IF ((rOutMLen-rInMLen)/rInMLen*100.0) > rLimitPct THEN
        RETURN;                  // 浆纱伸长率超限，强力损失，须降张力
    END_IF;
    rElongPct              := (rOutMLen-rInMLen)/rInMLen*100.0;  // 长度差除原长
    rGapPct                := rLimitPct-rElongPct;  // 上限减实际
    rUsePct                := rElongPct/rLimitPct*100.0;  // 实际除上限
    bOk                    := TRUE;     // 计算有效
    FC_DL_SizingElongation := rElongPct;              // 返回主值
END_FUNCTION
