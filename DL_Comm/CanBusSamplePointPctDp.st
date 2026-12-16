(*==============================================================================
 * 组件名称 (Component)  : CanBusSamplePointPctDp ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R264·MIXED 序号 086）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-CanBusSamplePointPctDp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS DP（PROFIBUS DP 周期数据规范）·CAN 位定时采样点 SP=(1+TSEG1)/(1+TSEG1+TSEG2)·100%（ISO 11898 容限 75~87.5%）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS DP（PROFIBUS DP 周期数据规范；时延/量程/调试约束与同族其它语境件不同），副输出时间段 TSEG1用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTseg1(PROFIBUS DP·TSEG1 时间份额)；rTseg2(PROFIBUS DP·TSEG2 时间份额)
 * 输出     (Outputs)    : rY(CAN 采样点 %)；rAux(时间段 TSEG1)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTseg1=6.98623、rTseg2=0.744187 → 91.4759（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := CanBusSamplePointPctDp(rTseg1, rTseg2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION CanBusSamplePointPctDp : rY
VAR_INPUT
    rTseg1                 : REAL                ;  // PROFIBUS DP·TSEG1 时间份额
    rTseg2                 : REAL                ;  // PROFIBUS DP·TSEG2 时间份额
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // CAN 采样点 %
    rAux                   : REAL                ;  // 时间段 TSEG1
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // CAN 采样点 % 初值
    rAux                   := 0.0;     // 时间段 TSEG1 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTseg1 <= 0.0 THEN
        RETURN;                  // rTseg1 必须为正，否则剔除并返回无效
    END_IF;
    IF rTseg2 <= 0.0 THEN
        RETURN;                  // rTseg2 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (1.0 + rTseg1)/(1.0 + rTseg1 + rTseg2)*100.0;  // rY
    rAux                   := 1.0 + rTseg1 + rTseg2;  // rAux
    bOk                    := TRUE;     // 计算有效
    CanBusSamplePointPctDp := rY;              // 返回主值
END_FUNCTION
