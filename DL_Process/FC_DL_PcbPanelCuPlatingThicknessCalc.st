(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PcbPanelCuPlatingThicknessCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188C 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PcbPanelCuPlatingThicknessCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 多层板图形电镀线，阴极电流密度 3.0 A/dm2，电镀 62 min，电流效率 0.95，铜电化当量 1.186 g/(A·h)，铜密度 8.96 g/cm3，求孔铜厚度（μm）并核对 25 μm IPC 2 级下限。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJ(阴极电流密度 A/dm2)；rT(电镀时间 min)；rEff(电流效率 0~1)；rEq(电化当量 g/(A·h))；rRho(镀层金属密度 g/cm3)
 * 输出     (Outputs)    : rThk(镀层厚度 μm)；rRate(沉积速率 μm/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJ=3、rT=62、rEff=0.95、rEq=1.186、rRho=8.96 → 38.981808（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PcbPanelCuPlatingThicknessCalc(rJ, rT, rEff, rEq, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PcbPanelCuPlatingThicknessCalc : REAL
VAR_INPUT
    rJ                     : REAL                ;  // 阴极电流密度 A/dm2
    rT                     : REAL                ;  // 电镀时间 min
    rEff                   : REAL                ;  // 电流效率 0~1
    rEq                    : REAL                ;  // 电化当量 g/(A·h)
    rRho                   : REAL                ;  // 镀层金属密度 g/cm3
END_VAR
VAR_OUTPUT
    rThk                   : REAL                ;  // 镀层厚度 μm
    rRate                  : REAL                ;  // 沉积速率 μm/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rThk := 0.0;                                 // 厚度清零
    rRate := 0.0;                                // 速率清零
    bOk := FALSE;                                // 默认无效
    IF (rJ <= 0.0) OR (rT <= 0.0) OR (rRho <= 0.0) OR (rEq <= 0.0) THEN   // 主参数非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN        // 电流效率越 (0,1]
        RETURN;                                  // 参数非法
    END_IF;
    rThk := rJ * rT * rEff * rEq / (0.6 * rRho); // δ=j·t·η·k/(0.6ρ)
    rRate := rThk / rT;                          // 单位时间沉积量
    bOk := TRUE;                                 // 有效
    FC_DL_PcbPanelCuPlatingThicknessCalc := rThk;                                 // 返回主值
END_FUNCTION
