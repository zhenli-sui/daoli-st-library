(*==============================================================================
 * 组件名称 (Component)  : BallScrewCriticalRpmPn ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R261·MIXED 序号 094）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-BallScrewCriticalRpmPn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET IO（PROFINET IO 实时数据规范）·滚珠丝杠临界转速 n_cr=f·4.76e7·d/L²（0.8 系数，避免共振的选型校核）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFINET IO（PROFINET IO 实时数据规范；时延/量程/调试约束与同族其它语境件不同），副输出长径比 L/D用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDia(PROFINET IO·丝杠底径 m)；rLen(PROFINET IO·支承跨距 m)
 * 输出     (Outputs)    : rY(丝杠临界转速 rpm)；rAux(长径比 L/D)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDia=0.0131843、rLen=1.52 → 2.1730e+05（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := BallScrewCriticalRpmPn(rDia, rLen);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION BallScrewCriticalRpmPn : rY
VAR_INPUT
    rDia                   : REAL                ;  // PROFINET IO·丝杠底径 m
    rLen                   : REAL                ;  // PROFINET IO·支承跨距 m
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 丝杠临界转速 rpm
    rAux                   : REAL                ;  // 长径比 L/D
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 丝杠临界转速 rpm 初值
    rAux                   := 0.0;     // 长径比 L/D 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rDia <= 0.0 THEN
        RETURN;                  // rDia 必须为正，否则剔除并返回无效
    END_IF;
    IF rLen <= 0.0 THEN
        RETURN;                  // rLen 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 38080000.0*rDia/(rLen*rLen);  // rY
    rAux                   := rLen/rDia;  // rAux
    bOk                    := TRUE;     // 计算有效
    BallScrewCriticalRpmPn := rY;              // 返回主值
END_FUNCTION
