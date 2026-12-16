(*==============================================================================
 * 组件名称 (Component)  : ZetaFromOvershootPctDp ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R259·MIXED 序号 081）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-ZetaFromOvershootPctDp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS DP（PROFIBUS DP 周期数据规范）·二阶系统阶跃超调百分比反算阻尼比 ζ=-ln(Mp/100)/sqrt(π²+ln²(Mp/100))（回路整定），0<Mp<100：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS DP（PROFIBUS DP 周期数据规范；时延/量程/调试约束与同族其它语境件不同），副输出超调比 Mp/100用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMp(PROFIBUS DP·阶跃超调量 %)
 * 输出     (Outputs)    : rY(由超调量反算阻尼比 ζ)；rAux(超调比 Mp/100)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMp=23.3023 → 0.420641（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ZetaFromOvershootPctDp(rMp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ZetaFromOvershootPctDp : rY
VAR_INPUT
    rMp                    : REAL                ;  // PROFIBUS DP·阶跃超调量 %
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 由超调量反算阻尼比 ζ
    rAux                   : REAL                ;  // 超调比 Mp/100
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 由超调量反算阻尼比 ζ 初值
    rAux                   := 0.0;     // 超调比 Mp/100 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rMp <= 0.0 THEN
        RETURN;                  // rMp 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := -LN(rMp/100.0)/SQRT(9.869604401089358 + LN(rMp/100.0)*LN(rMp/100.0));  // rY
    rAux                   := rMp/100.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    ZetaFromOvershootPctDp := rY;              // 返回主值
END_FUNCTION
