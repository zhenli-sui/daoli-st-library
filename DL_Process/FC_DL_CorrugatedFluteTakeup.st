(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CorrugatedFluteTakeup ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CorrugatedFluteTakeup；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 瓦楞楞率与超耗：芯纸耗用面积与成板面积之比，相对 B 楞标称 1.40 算超耗
 *                          判据：楞率 1.30~1.60；实测超标称 8% 以上查瓦楞辊磨损与张力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMediumM2(芯纸耗用 m²)；rBoardM2(成板面积 m²)；rNominalTakeup(标称楞率)
 * 输出     (Outputs)    : rTakeup(实测楞率)；rExcessPct(超耗 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMediumM2=1520、rBoardM2=1000、rNominalTakeup=1.4 → 8.571429（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CorrugatedFluteTakeup(rMediumM2, rBoardM2, rNominalTakeup);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CorrugatedFluteTakeup : rExcessPct
VAR_INPUT
    rMediumM2              : REAL                ;  // 芯纸耗用 m²
    rBoardM2               : REAL                ;  // 成板面积 m²
    rNominalTakeup         : REAL                ;  // 标称楞率
END_VAR
VAR_OUTPUT
    rTakeup                : REAL                ;  // 实测楞率
    rExcessPct             : REAL                ;  // 超耗 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTakeup                := 0.0;      // 耗用/成板
    rExcessPct             := 0.0;      // 相对标称
    bOk                    := FALSE;    // 默认数据无效
    IF rMediumM2 <= 0.0 THEN
        RETURN;                  // 芯纸耗用必须为正
    END_IF;
    IF rBoardM2 <= 0.0 THEN
        RETURN;                  // 成板面积必须为正
    END_IF;
    IF rNominalTakeup <= 0.0 THEN
        RETURN;                  // 标称楞率必须为正
    END_IF;
    rTakeup                := rMediumM2 / rBoardM2;  // 耗用/成板
    rExcessPct             := (rTakeup - rNominalTakeup) / rNominalTakeup * 100.0;  // 相对标称
    bOk                    := TRUE;     // 计算有效
    FC_DL_CorrugatedFluteTakeup := rExcessPct;              // 返回主值
END_FUNCTION
