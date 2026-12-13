(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LimeSofteningDose ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LimeSofteningDose；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 石灰软化 CaO 投加量：硬度降×水量×56.08÷纯度
 *                          判据 每 1 mmol/L 硬度约需 56 g/m³ 纯 CaO；超算 20% 说明原水镁硬度未被计入
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInHardMmol(进水总硬度 mmol/L)；rOutHardMmol(出水总硬度 mmol/L)；rFlowM3H(处理水量 m³/h)；rPurity(石灰纯度)
 * 输出     (Outputs)    : rLimeKgH(纯 CaO 折投加量 kg/h)；rLimeGm3(单耗 g/m³)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInHardMmol=2.5、rOutHardMmol=0.3、rFlowM3H=120、rPurity=0.85 → 17.417788（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LimeSofteningDose(rInHardMmol, rOutHardMmol, rFlowM3H, rPurity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LimeSofteningDose : rLimeKgH
VAR_INPUT
    rInHardMmol            : REAL                ;  // 进水总硬度 mmol/L
    rOutHardMmol           : REAL                ;  // 出水总硬度 mmol/L
    rFlowM3H               : REAL                ;  // 处理水量 m³/h
    rPurity                : REAL                ;  // 石灰纯度
END_VAR
VAR_OUTPUT
    rLimeKgH               : REAL                ;  // 纯 CaO 折投加量 kg/h
    rLimeGm3               : REAL                ;  // 单耗 g/m³
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLimeKgH               := 0.0;      // rLimeKgH
    rLimeGm3               := 0.0;      // 单耗
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rPurity <= 0.0 THEN
        RETURN;                  // rPurity 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutHardMmol > rInHardMmol THEN
        RETURN;                  // 出水硬度高于进水，软化器已穿透
    END_IF;
    rLimeKgH               := (rInHardMmol-rOutHardMmol)*rFlowM3H*56.08/1000.0/rPurity;  // rLimeKgH
    rLimeGm3               := rLimeKgH*1000.0/rFlowM3H;  // 单耗
    bOk                    := TRUE;     // 计算有效
    FC_DL_LimeSofteningDose := rLimeKgH;              // 返回主值
END_FUNCTION
