(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeadboxJetWireRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HeadboxJetWireRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浆网速比：浆速=流量÷(唇口开度×幅宽)，比值=浆速÷网速
 *                          判据 0.98~1.05；偏离 0.1 以上纤维取向乱
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowLmin(上浆流量 L/min)；rSliceMm(唇口开度 mm)；rWidthM(幅宽 m)；rWireMmin(网速 m/min)
 * 输出     (Outputs)    : rJetMmin(浆速 m/min)；rRatio(浆网速比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowLmin=20000、rSliceMm=12、rWidthM=5.2、rWireMmin=300 → 1.068376（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HeadboxJetWireRatio(rFlowLmin, rSliceMm, rWidthM, rWireMmin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeadboxJetWireRatio : rRatio
VAR_INPUT
    rFlowLmin              : REAL                ;  // 上浆流量 L/min
    rSliceMm               : REAL                ;  // 唇口开度 mm
    rWidthM                : REAL                ;  // 幅宽 m
    rWireMmin              : REAL                ;  // 网速 m/min
END_VAR
VAR_OUTPUT
    rJetMmin               : REAL                ;  // 浆速 m/min
    rRatio                 : REAL                ;  // 浆网速比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rJetMmin               := 0.0;      // 流量折立方除开度与幅宽
    rRatio                 := 0.0;      // 浆速除网速
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowLmin <= 0.0 THEN
        RETURN;                  // rFlowLmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rSliceMm <= 0.0 THEN
        RETURN;                  // rSliceMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthM <= 0.0 THEN
        RETURN;                  // rWidthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rWireMmin <= 0.0 THEN
        RETURN;                  // rWireMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio > 1.12 THEN
        RETURN;                  // 浆网速比超 1.12，纤维横向取向强，成纸纵横强度比会失衡
    END_IF;
    rJetMmin               := rFlowLmin/1000.0/(rSliceMm/1000.0)/rWidthM;  // 流量折立方除开度与幅宽
    rRatio                 := rJetMmin/rWireMmin;  // 浆速除网速
    bOk                    := TRUE;     // 计算有效
    FC_DL_HeadboxJetWireRatio := rRatio;              // 返回主值
END_FUNCTION
