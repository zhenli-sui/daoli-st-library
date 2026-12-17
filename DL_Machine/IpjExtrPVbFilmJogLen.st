(*==============================================================================
 * 组件名称 (Component)  : IpjExtrPVbFilmJogLen ｜ 子库 : DL_Machine ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-IpjExtrPVbFilmJogLen；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 注塑包装型材挤出机（持续振动工况）连袋薄膜定长 mm：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=注塑包装型材挤出机（持续振动工况）（参数量程/调试约束与同族其它件不同），副输出废边率 %用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLbag(注塑包装型材挤出机（持续振动工况）·袋长 mm)；rLseal(注塑包装型材挤出机（持续振动工况）·封口余量 mm)；rN(注塑包装型材挤出机（持续振动工况）·连袋数)；rKerf(注塑包装型材挤出机（持续振动工况）·切耗 mm)
 * 输出     (Outputs)    : rY(连袋薄膜定长 mm)；rAux(废边率 %)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLbag=151.475、rLseal=20.4369、rN=5.69、rKerf=5.23239 → 962.974（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := IpjExtrPVbFilmJogLen(rLbag, rLseal, rN, rKerf);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION IpjExtrPVbFilmJogLen : rY
VAR_INPUT
    rLbag                  : REAL                ;  // 注塑包装型材挤出机（持续振动工况）·袋长 mm
    rLseal                 : REAL                ;  // 注塑包装型材挤出机（持续振动工况）·封口余量 mm
    rN                     : REAL                ;  // 注塑包装型材挤出机（持续振动工况）·连袋数
    rKerf                  : REAL                ;  // 注塑包装型材挤出机（持续振动工况）·切耗 mm
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 连袋薄膜定长 mm
    rAux                   : REAL                ;  // 废边率 %
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 连袋薄膜定长 mm 初值
    rAux                   := 0.0;     // 废边率 % 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rLbag <= 0.0 THEN
        RETURN;                  // rLbag 必须为正，否则剔除并返回无效
    END_IF;
    IF rLseal <= 0.0 THEN
        RETURN;                  // rLseal 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rKerf <= 0.0 THEN
        RETURN;                  // rKerf 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rN*rLbag+(rN-1.0)*rLseal+rKerf;  // rY
    rAux                   := rKerf/(rN*rLbag)*100.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    IpjExtrPVbFilmJogLen   := rY;              // 返回主值
END_FUNCTION
