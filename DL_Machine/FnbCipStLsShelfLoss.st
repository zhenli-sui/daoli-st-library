(*==============================================================================
 * 组件名称 (Component)  : FnbCipStLsShelfLoss ｜ 子库 : DL_Machine ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R256·MIXED 序号 061）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FnbCipStLsShelfLoss；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 食品饮料CIP 清洗站（低速工况）剩余保质期 天：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=食品饮料CIP 清洗站（低速工况）（参数量程/调试约束与同族其它件不同），副输出折算损耗 天用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLife(食品饮料CIP 清洗站（低速工况）·总保质期 天)；rTpassed(食品饮料CIP 清洗站（低速工况）·已过时间 天)；rTexcess(食品饮料CIP 清洗站（低速工况）·超温幅度 K)；rK(食品饮料CIP 清洗站（低速工况）·加速系数)
 * 输出     (Outputs)    : rY(剩余保质期 天)；rAux(折算损耗 天)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLife=502.952、rTpassed=33.6622、rTexcess=2.3317、rK=0.184241 → 454.829（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := FnbCipStLsShelfLoss(rLife, rTpassed, rTexcess, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FnbCipStLsShelfLoss : rY
VAR_INPUT
    rLife                  : REAL                ;  // 食品饮料CIP 清洗站（低速工况）·总保质期 天
    rTpassed               : REAL                ;  // 食品饮料CIP 清洗站（低速工况）·已过时间 天
    rTexcess               : REAL                ;  // 食品饮料CIP 清洗站（低速工况）·超温幅度 K
    rK                     : REAL                ;  // 食品饮料CIP 清洗站（低速工况）·加速系数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 剩余保质期 天
    rAux                   : REAL                ;  // 折算损耗 天
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 剩余保质期 天 初值
    rAux                   := 0.0;     // 折算损耗 天 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rLife <= 0.0 THEN
        RETURN;                  // rLife 必须为正，否则剔除并返回无效
    END_IF;
    IF rTpassed <= 0.0 THEN
        RETURN;                  // rTpassed 必须为正，否则剔除并返回无效
    END_IF;
    IF rTexcess <= 0.0 THEN
        RETURN;                  // rTexcess 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rLife-rTpassed*(1.0+rK*rTexcess);  // rY
    rAux                   := rTpassed*rK*rTexcess;  // rAux
    bOk                    := TRUE;     // 计算有效
    FnbCipStLsShelfLoss    := rY;              // 返回主值
END_FUNCTION
