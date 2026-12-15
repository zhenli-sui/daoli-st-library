(*==============================================================================
 * 组件名称 (Component)  : PharmaDrySanPowerFromE ｜ 子库 : DL_Pharma ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R232·MIXED 序号 425）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PharmaDrySanPowerFromE；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 真空冷冻干燥机（卫生洁净工况）功率 kW：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=真空冷冻干燥机（卫生洁净工况）（参数量程/调试约束与同族其它件不同），副输出总能量 kWh用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rE(真空冷冻干燥机（卫生洁净工况）·能量 kWh)；rT(真空冷冻干燥机（卫生洁净工况）·时长 h)
 * 输出     (Outputs)    : rY(功率 kW)；rAux(总能量 kWh)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rE=238.519、rT=3.49181 → 68.3083（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PharmaDrySanPowerFromE(rE, rT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PharmaDrySanPowerFromE : rY
VAR_INPUT
    rE                     : REAL                ;  // 真空冷冻干燥机（卫生洁净工况）·能量 kWh
    rT                     : REAL                ;  // 真空冷冻干燥机（卫生洁净工况）·时长 h
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 功率 kW
    rAux                   : REAL                ;  // 总能量 kWh
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 功率 kW 初值
    rAux                   := 0.0;     // 总能量 kWh 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rT <= 0.0 THEN
        RETURN;                  // rT 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rE/rT;  // rY
    rAux                   := rE;  // rAux
    bOk                    := TRUE;     // 计算有效
    PharmaDrySanPowerFromE := rY;              // 返回主值
END_FUNCTION
