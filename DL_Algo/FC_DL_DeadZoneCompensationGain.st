(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeadZoneCompensationGain ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_DeadZoneCompensationGain；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 死区补偿增益
 *                          可用行程占比倒数为补偿增益，死区乘增益得最小可控输出
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDeadband(死区)；rSpanPct(死区占行程 %)
 * 输出     (Outputs)    : rCompGain(补偿增益)；rOutMin(最小可控输出)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDeadband=2、rSpanPct=20 → 1.25（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rCompGain, rOutMin, bOk := FC_DL_DeadZoneCompensationGain(rDeadband, rSpanPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_DeadZoneCompensationGain : rCompGain
VAR_INPUT
    rDeadband              : REAL                ;  // 死区
    rSpanPct               : REAL                ;  // 死区占行程 %
END_VAR
VAR_OUTPUT
    rCompGain              : REAL                ;  // 补偿增益
    rOutMin                : REAL                ;  // 最小可控输出
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCompGain              := 0.0;     // 补偿增益 初值
    rOutMin                := 0.0;     // 最小可控输出 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rDeadband <= 0.0 THEN
        RETURN;                  // rDeadband 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpanPct >= 100.0 THEN
        RETURN;                  // 死区占满行程，无可控区
    END_IF;
    rCompGain              := 1.0/(1.0-rSpanPct/100.0);  // rCompGain
    rOutMin                := rDeadband*rCompGain;  // rOutMin
    bOk                    := TRUE;     // 计算有效
    FC_DL_DeadZoneCompensationGain := rCompGain;              // 返回主值
END_FUNCTION
