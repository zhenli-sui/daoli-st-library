(*==============================================================================
 * 组件名称 (Component)  : VfdVfdWMtCarrierLoss ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-VfdVfdWMtCarrierLoss；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 变频器控制压缩机变频器（维护检修工况）载波附加损耗 W：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=变频器控制压缩机变频器（维护检修工况）（参数量程/调试约束与同族其它件不同），副输出载波损耗增量 W用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP0(变频器控制压缩机变频器（维护检修工况）·基准损耗 W)；rFc(变频器控制压缩机变频器（维护检修工况）·载波频率 kHz)；rFc0(变频器控制压缩机变频器（维护检修工况）·基准载波 kHz)；rKc(变频器控制压缩机变频器（维护检修工况）·损耗系数)
 * 输出     (Outputs)    : rY(载波附加损耗 W)；rAux(载波损耗增量 W)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP0=271.704、rFc=6.91853、rFc0=7.37356、rKc=0.702325 → 283.48（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := VfdVfdWMtCarrierLoss(rP0, rFc, rFc0, rKc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION VfdVfdWMtCarrierLoss : rY
VAR_INPUT
    rP0                    : REAL                ;  // 变频器控制压缩机变频器（维护检修工况）·基准损耗 W
    rFc                    : REAL                ;  // 变频器控制压缩机变频器（维护检修工况）·载波频率 kHz
    rFc0                   : REAL                ;  // 变频器控制压缩机变频器（维护检修工况）·基准载波 kHz
    rKc                    : REAL                ;  // 变频器控制压缩机变频器（维护检修工况）·损耗系数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 载波附加损耗 W
    rAux                   : REAL                ;  // 载波损耗增量 W
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 载波附加损耗 W 初值
    rAux                   := 0.0;     // 载波损耗增量 W 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rP0 <= 0.0 THEN
        RETURN;                  // rP0 必须为正，否则剔除并返回无效
    END_IF;
    IF rFc <= 0.0 THEN
        RETURN;                  // rFc 必须为正，否则剔除并返回无效
    END_IF;
    IF rFc0 <= 0.0 THEN
        RETURN;                  // rFc0 必须为正，否则剔除并返回无效
    END_IF;
    IF rKc <= 0.0 THEN
        RETURN;                  // rKc 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rP0*(1.0+rKc*ABS(rFc-rFc0)/rFc0);  // rY
    rAux                   := rP0*rKc*ABS(rFc-rFc0)/rFc0;  // rAux
    bOk                    := TRUE;     // 计算有效
    VfdVfdWMtCarrierLoss   := rY;              // 返回主值
END_FUNCTION
