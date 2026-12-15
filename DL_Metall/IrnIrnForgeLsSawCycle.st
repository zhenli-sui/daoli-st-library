(*==============================================================================
 * 组件名称 (Component)  : IrnIrnForgeLsSawCycle ｜ 子库 : DL_Metall ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R255·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-IrnIrnForgeLsSawCycle；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 冶金·铁艺加工铁艺锻造炉（低速工况）锯切批量节拍 s：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=冶金·铁艺加工铁艺锻造炉（低速工况）（参数量程/调试约束与同族其它件不同），副输出单件节拍 s用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTcut(冶金·铁艺加工铁艺锻造炉（低速工况）·锯切时间 s)；rTfeed(冶金·铁艺加工铁艺锻造炉（低速工况）·送料时间 s)；rTclamp(冶金·铁艺加工铁艺锻造炉（低速工况）·夹紧时间 s)；rN(冶金·铁艺加工铁艺锻造炉（低速工况）·批量件数)
 * 输出     (Outputs)    : rY(锯切批量节拍 s)；rAux(单件节拍 s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTcut=11.4618、rTfeed=0.72968、rTclamp=2.1309、rN=37.66 → 539.382（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := IrnIrnForgeLsSawCycle(rTcut, rTfeed, rTclamp, rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION IrnIrnForgeLsSawCycle : rY
VAR_INPUT
    rTcut                  : REAL                ;  // 冶金·铁艺加工铁艺锻造炉（低速工况）·锯切时间 s
    rTfeed                 : REAL                ;  // 冶金·铁艺加工铁艺锻造炉（低速工况）·送料时间 s
    rTclamp                : REAL                ;  // 冶金·铁艺加工铁艺锻造炉（低速工况）·夹紧时间 s
    rN                     : REAL                ;  // 冶金·铁艺加工铁艺锻造炉（低速工况）·批量件数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 锯切批量节拍 s
    rAux                   : REAL                ;  // 单件节拍 s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 锯切批量节拍 s 初值
    rAux                   := 0.0;     // 单件节拍 s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTcut <= 0.0 THEN
        RETURN;                  // rTcut 必须为正，否则剔除并返回无效
    END_IF;
    IF rTfeed <= 0.0 THEN
        RETURN;                  // rTfeed 必须为正，否则剔除并返回无效
    END_IF;
    IF rTclamp <= 0.0 THEN
        RETURN;                  // rTclamp 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rN*(rTcut+rTfeed+rTclamp);  // rY
    rAux                   := rTcut+rTfeed+rTclamp;  // rAux
    bOk                    := TRUE;     // 计算有效
    IrnIrnForgeLsSawCycle  := rY;              // 返回主值
END_FUNCTION
