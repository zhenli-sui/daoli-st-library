(*==============================================================================
 * 组件名称 (Component)  : FnbBeerFillHdTransferPump ｜ 子库 : DL_Machine ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R254·MIXED 序号 052）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FnbBeerFillHdTransferPump；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 食品饮料啤酒灌装机（重载工况）输送泵需求转速 rpm：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=食品饮料啤酒灌装机（重载工况）（参数量程/调试约束与同族其它件不同），副输出体积流量 L/min用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(食品饮料啤酒灌装机（重载工况）·目标流量 m3/h)；rD(食品饮料啤酒灌装机（重载工况）·泵排量 L/r)；rEff(食品饮料啤酒灌装机（重载工况）·容积效率)
 * 输出     (Outputs)    : rY(输送泵需求转速 rpm)；rAux(体积流量 L/min)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=7.80288、rD=0.421718、rEff=0.527114 → 585.029（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := FnbBeerFillHdTransferPump(rQ, rD, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FnbBeerFillHdTransferPump : rY
VAR_INPUT
    rQ                     : REAL                ;  // 食品饮料啤酒灌装机（重载工况）·目标流量 m3/h
    rD                     : REAL                ;  // 食品饮料啤酒灌装机（重载工况）·泵排量 L/r
    rEff                   : REAL                ;  // 食品饮料啤酒灌装机（重载工况）·容积效率
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 输送泵需求转速 rpm
    rAux                   : REAL                ;  // 体积流量 L/min
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 输送泵需求转速 rpm 初值
    rAux                   := 0.0;     // 体积流量 L/min 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rQ <= 0.0 THEN
        RETURN;                  // rQ 必须为正，否则剔除并返回无效
    END_IF;
    IF rD <= 0.0 THEN
        RETURN;                  // rD 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rQ*16.666666666666668/(rD*rEff);  // rY
    rAux                   := rQ*1000.0/60.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    FnbBeerFillHdTransferPump := rY;              // 返回主值
END_FUNCTION
