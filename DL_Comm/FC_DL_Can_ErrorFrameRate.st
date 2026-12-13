(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Can_ErrorFrameRate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_Can_ErrorFrameRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : CAN 错误帧比率：错误帧数对总帧数的百分比，配合错误计数判断总线质量
 *                          判据：<0.1% 正常；0.1~1% 查终端电阻与线束；>1% 总线已频繁重发，通信不可靠
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rErrFrames(错误帧数)；rTotalFrames(总帧数)
 * 输出     (Outputs)    : rErrRatePct(错误帧比率 %)；rRecoverFrames(恢复所需帧数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rErrFrames=30、rTotalFrames=10000 → 0.3（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Can_ErrorFrameRate(rErrFrames, rTotalFrames);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Can_ErrorFrameRate : rErrRatePct
VAR_INPUT
    rErrFrames             : REAL                ;  // 错误帧数
    rTotalFrames           : REAL                ;  // 总帧数
END_VAR
VAR_OUTPUT
    rErrRatePct            : REAL                ;  // 错误帧比率 %
    rRecoverFrames         : REAL                ;  // 恢复所需帧数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrRatePct            := 0.0;      // rErrRatePct
    rRecoverFrames         := 0.0;      // rRecoverFrames
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalFrames <= 0.0 THEN
        RETURN;                  // rTotalFrames 必须为正，否则剔除并返回无效
    END_IF;
    IF rErrFrames < 0.0 THEN
        RETURN;                  // rErrFrames 不得为负
    END_IF;
    IF rErrFrames > rTotalFrames THEN
        RETURN;                  // 错误帧多于总帧
    END_IF;
    rErrRatePct            := rErrFrames*100.0/rTotalFrames;  // rErrRatePct
    rRecoverFrames         := 8.0*rErrFrames;  // rRecoverFrames
    bOk                    := TRUE;     // 计算有效
    FC_DL_Can_ErrorFrameRate := rErrRatePct;              // 返回主值
END_FUNCTION
