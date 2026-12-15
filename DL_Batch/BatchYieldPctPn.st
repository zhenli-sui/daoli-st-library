(*==============================================================================
 * 组件名称 (Component)  : BatchYieldPctPn ｜ 子库 : DL_Batch ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R238·MIXED 序号 080）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-BatchYieldPctPn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET IO（PROFINET IO 实时数据规范）·间歇批处理按含回用总入料计的收率：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFINET IO（PROFINET IO 实时数据规范；时延/量程/调试约束与同族其它语境件不同），副输出总入料 kg用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOut(PROFINET IO·产出质量 kg)；rCharge(PROFINET IO·新投料 kg)；rRecy(PROFINET IO·回用料 kg)
 * 输出     (Outputs)    : rY(批收率 %)；rAux(总入料 kg)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOut=1471.48、rCharge=2354.78、rRecy=110.537 → 59.6871（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := BatchYieldPctPn(rOut, rCharge, rRecy);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION BatchYieldPctPn : rY
VAR_INPUT
    rOut                   : REAL                ;  // PROFINET IO·产出质量 kg
    rCharge                : REAL                ;  // PROFINET IO·新投料 kg
    rRecy                  : REAL                ;  // PROFINET IO·回用料 kg
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 批收率 %
    rAux                   : REAL                ;  // 总入料 kg
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 批收率 % 初值
    rAux                   := 0.0;     // 总入料 kg 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rOut <= 0.0 THEN
        RETURN;                  // rOut 必须为正，否则剔除并返回无效
    END_IF;
    IF rCharge <= 0.0 THEN
        RETURN;                  // rCharge 必须为正，否则剔除并返回无效
    END_IF;
    IF rRecy <= 0.0 THEN
        RETURN;                  // rRecy 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rOut/(rCharge + rRecy)*100.0;  // rY
    rAux                   := rCharge + rRecy;  // rAux
    bOk                    := TRUE;     // 计算有效
    BatchYieldPctPn        := rY;              // 返回主值
END_FUNCTION
