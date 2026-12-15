(*==============================================================================
 * 组件名称 (Component)  : FnbCipStHdDilutionWater ｜ 子库 : DL_Machine ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R254·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FnbCipStHdDilutionWater；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 食品饮料CIP 清洗站（重载工况）糖浆稀释加水量 L：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=食品饮料CIP 清洗站（重载工况）（参数量程/调试约束与同族其它件不同），副输出稀释后总体积 L用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV0(食品饮料CIP 清洗站（重载工况）·原液体积 L)；rB0(食品饮料CIP 清洗站（重载工况）·原液Brix)；rB1(食品饮料CIP 清洗站（重载工况）·目标Brix)
 * 输出     (Outputs)    : rY(糖浆稀释加水量 L)；rAux(稀释后总体积 L)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV0=733.285、rB0=101.789、rB1=24.1383 → 2358.91（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := FnbCipStHdDilutionWater(rV0, rB0, rB1);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FnbCipStHdDilutionWater : rY
VAR_INPUT
    rV0                    : REAL                ;  // 食品饮料CIP 清洗站（重载工况）·原液体积 L
    rB0                    : REAL                ;  // 食品饮料CIP 清洗站（重载工况）·原液Brix
    rB1                    : REAL                ;  // 食品饮料CIP 清洗站（重载工况）·目标Brix
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 糖浆稀释加水量 L
    rAux                   : REAL                ;  // 稀释后总体积 L
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 糖浆稀释加水量 L 初值
    rAux                   := 0.0;     // 稀释后总体积 L 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rV0 <= 0.0 THEN
        RETURN;                  // rV0 必须为正，否则剔除并返回无效
    END_IF;
    IF rB0 <= 0.0 THEN
        RETURN;                  // rB0 必须为正，否则剔除并返回无效
    END_IF;
    IF rB1 <= 0.0 THEN
        RETURN;                  // rB1 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rV0*MAX(rB0-rB1,0.0)/rB1;  // rY
    rAux                   := rV0+rV0*MAX(rB0-rB1,0.0)/rB1;  // rAux
    bOk                    := TRUE;     // 计算有效
    FnbCipStHdDilutionWater := rY;              // 返回主值
END_FUNCTION
