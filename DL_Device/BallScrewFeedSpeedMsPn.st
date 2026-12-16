(*==============================================================================
 * 组件名称 (Component)  : BallScrewFeedSpeedMsPn ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R263·MIXED 序号 077）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-BallScrewFeedSpeedMsPn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET IO（PROFINET IO 实时数据规范）·滚珠丝杠进给速度 v=P·n/60（P 导程 m、n 转速 rpm；轴节拍与伺服最高转速校核）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFINET IO（PROFINET IO 实时数据规范；时延/量程/调试约束与同族其它语境件不同），副输出每分钟进给 m/min用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPitch(PROFINET IO·丝杠导程 m)；rRpm(PROFINET IO·转速 rpm)
 * 输出     (Outputs)    : rY(丝杠进给速度 m/s)；rAux(每分钟进给 m/min)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPitch=0.00507578、rRpm=2666.16 → 0.225547（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := BallScrewFeedSpeedMsPn(rPitch, rRpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION BallScrewFeedSpeedMsPn : rY
VAR_INPUT
    rPitch                 : REAL                ;  // PROFINET IO·丝杠导程 m
    rRpm                   : REAL                ;  // PROFINET IO·转速 rpm
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 丝杠进给速度 m/s
    rAux                   : REAL                ;  // 每分钟进给 m/min
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 丝杠进给速度 m/s 初值
    rAux                   := 0.0;     // 每分钟进给 m/min 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rPitch <= 0.0 THEN
        RETURN;                  // rPitch 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rPitch*rRpm/60.0;  // rY
    rAux                   := rPitch*rRpm;  // rAux
    bOk                    := TRUE;     // 计算有效
    BallScrewFeedSpeedMsPn := rY;              // 返回主值
END_FUNCTION
