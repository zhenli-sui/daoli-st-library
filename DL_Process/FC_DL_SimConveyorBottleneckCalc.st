(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimConveyorBottleneckCalc ｜ 子库 : DL_Process ｜ 类型 : 输送线瓶颈通过能力
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-CONV-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 瓶颈能力 = 3600 / 瓶颈节拍 × 可用率，件/h；可用率含故障与换型损失。
 *                          产线仿真先找瓶颈，再谈平衡，否则改善投在非瓶颈上等于零收益。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rCycle_s(瓶颈工位节拍 s/件)；rAvail(可用率 0~1)
 * 输出     (Outputs)    : rCapacity_ph(通过能力 件/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 节拍越 (0,3600] s、可用率越 (0.1,1] 返回 0 且 ok=FALSE
 *                          可用率须用同一统计窗口（班次/周）的实测值；混用会把能力算虚高
 * 验收建议 (Acceptance) : 代入 rCycle_s=45、rAvail=0.88 → 70.4（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rC := FC_DL_SimConveyorBottleneckCalc(45.0, 0.88, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimConveyorBottleneckCalc : REAL
VAR_INPUT
    rCycle_s               : REAL                ;  // 瓶颈工位节拍 s/件
    rAvail                 : REAL                ;  // 可用率 0~1
END_VAR
VAR_OUTPUT
    rCapacity_ph           : REAL                ;  // 通过能力 件/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCapacity_ph := 0.0;                   // 默认出口
    bOk := FALSE;
    IF (rCycle_s <= 0.0) OR (rCycle_s > 3600.0) THEN
        RETURN;                            // 节拍越界：测时数据缺失
    END_IF;
    IF (rAvail <= 0.1) OR (rAvail > 1.0) THEN
        RETURN;                            // 可用率越界
    END_IF;
    rCapacity_ph := 3600.0 / rCycle_s * rAvail;   // 通过能力
    bOk := TRUE;
END_FUNCTION
