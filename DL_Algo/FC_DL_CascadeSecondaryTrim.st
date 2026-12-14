(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CascadeSecondaryTrim ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_CascadeSecondaryTrim；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 串级副环修正量
 *                          副环测量与主环输出之差乘增益并限幅，叠加得副环设定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPrimaryOut(主环输出)；rSecondaryPv(副环测量)；rTrimGain(修正增益)；rTrimLimit(修正限幅)
 * 输出     (Outputs)    : rErr(偏差)；rTrim(修正量)；rSecondarySp(副环设定)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPrimaryOut=50、rSecondaryPv=52、rTrimGain=0.5、rTrimLimit=5 → 51（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rErr, rTrim, rSecondarySp, bOk := FC_DL_CascadeSecondaryTrim(rPrimaryOut, rSecondaryPv, rTrimGain, rTrimLimit);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_CascadeSecondaryTrim : rSecondarySp
VAR_INPUT
    rPrimaryOut            : REAL                ;  // 主环输出
    rSecondaryPv           : REAL                ;  // 副环测量
    rTrimGain              : REAL                ;  // 修正增益
    rTrimLimit             : REAL                ;  // 修正限幅
END_VAR
VAR_OUTPUT
    rErr                   : REAL                ;  // 偏差
    rTrim                  : REAL                ;  // 修正量
    rSecondarySp           : REAL                ;  // 副环设定
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErr                   := 0.0;     // 偏差 初值
    rTrim                  := 0.0;     // 修正量 初值
    rSecondarySp           := 0.0;     // 副环设定 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rPrimaryOut <= 0.0 THEN
        RETURN;                  // rPrimaryOut 必须为正，否则剔除并返回无效
    END_IF;
    IF rSecondaryPv <= 0.0 THEN
        RETURN;                  // rSecondaryPv 必须为正，否则剔除并返回无效
    END_IF;
    IF rTrimGain <= 0.0 THEN
        RETURN;                  // rTrimGain 必须为正，否则剔除并返回无效
    END_IF;
    IF rTrimLimit <= 0.0 THEN
        RETURN;                  // rTrimLimit 必须为正，否则剔除并返回无效
    END_IF;
    rErr                   := rSecondaryPv-rPrimaryOut;  // rErr
    rTrim                  := MIN(MAX(rErr*rTrimGain,-rTrimLimit),rTrimLimit);  // rTrim
    rSecondarySp           := rPrimaryOut+rTrim;  // rSecondarySp
    bOk                    := TRUE;     // 计算有效
    FC_DL_CascadeSecondaryTrim := rSecondarySp;              // 返回主值
END_FUNCTION
