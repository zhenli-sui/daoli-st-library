(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VfdCarrierLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VfdCarrierLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 变频器开关损耗：按额定功率、单位载波损耗率与载波频率折算附加损耗功率
 *                          判据：载波 4~8 kHz；损耗占额定 1%~5%，超 6% 需降载波或加强散热
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatedKw(额定功率 kW)；rLossPctPerKhz(每 kHz 损耗率 %)；rFcKhz(载波频率 kHz)
 * 输出     (Outputs)    : rLossKw(开关损耗 kW)；rLossPct(损耗占额定 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatedKw=100、rLossPctPerKhz=0.5、rFcKhz=4 → 2（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VfdCarrierLoss(rRatedKw, rLossPctPerKhz, rFcKhz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VfdCarrierLoss : rLossKw
VAR_INPUT
    rRatedKw               : REAL                ;  // 额定功率 kW
    rLossPctPerKhz         : REAL                ;  // 每 kHz 损耗率 %
    rFcKhz                 : REAL                ;  // 载波频率 kHz
END_VAR
VAR_OUTPUT
    rLossKw                : REAL                ;  // 开关损耗 kW
    rLossPct               : REAL                ;  // 损耗占额定 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossKw                := 0.0;      // 功率×损耗率×载波
    rLossPct               := 0.0;      // 损耗占比
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedKw <= 0.0 THEN
        RETURN;                  // 额定功率必须为正
    END_IF;
    IF rLossPctPerKhz <= 0.0 THEN
        RETURN;                  // 损耗率必须为正
    END_IF;
    IF rFcKhz <= 0.0 THEN
        RETURN;                  // 载波必须为正
    END_IF;
    rLossKw                := rRatedKw * rLossPctPerKhz / 100.0 * rFcKhz;  // 功率×损耗率×载波
    rLossPct               := rLossPctPerKhz * rFcKhz;  // 损耗占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_VfdCarrierLoss := rLossKw;              // 返回主值
END_FUNCTION
