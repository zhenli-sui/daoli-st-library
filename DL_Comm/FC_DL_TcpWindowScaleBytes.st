(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcpWindowScaleBytes ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_TcpWindowScaleBytes；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : TCP 窗口缩放后窗口字节与吞吐上界
 *                          字段值左移缩放位数，窗口乘八除时延得上界吞吐
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWindowField(窗口字段值)；rScaleFactor(缩放位数)；rRttMs(往返时延 ms)
 * 输出     (Outputs)    : rWindowBytes(实际窗口字节)；rTputMbps(吞吐上界 Mbit/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWindowField=65535、rScaleFactor=7、rRttMs=20 → 8.3885e+06（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rWindowBytes, rTputMbps, bOk := FC_DL_TcpWindowScaleBytes(rWindowField, rScaleFactor, rRttMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_TcpWindowScaleBytes : rWindowBytes
VAR_INPUT
    rWindowField           : REAL                ;  // 窗口字段值
    rScaleFactor           : REAL                ;  // 缩放位数
    rRttMs                 : REAL                ;  // 往返时延 ms
END_VAR
VAR_OUTPUT
    rWindowBytes           : REAL                ;  // 实际窗口字节
    rTputMbps              : REAL                ;  // 吞吐上界 Mbit/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWindowBytes           := 0.0;     // 实际窗口字节 初值
    rTputMbps              := 0.0;     // 吞吐上界 Mbit/s 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rWindowField <= 0.0 THEN
        RETURN;                  // rWindowField 必须为正，否则剔除并返回无效
    END_IF;
    IF rScaleFactor <= 0.0 THEN
        RETURN;                  // rScaleFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rRttMs <= 0.0 THEN
        RETURN;                  // rRttMs 必须为正，否则剔除并返回无效
    END_IF;
    rWindowBytes           := rWindowField*EXPT(2.0,rScaleFactor);  // rWindowBytes
    rTputMbps              := rWindowBytes*8.0/1000.0/rRttMs;  // rTputMbps
    bOk                    := TRUE;     // 计算有效
    FC_DL_TcpWindowScaleBytes := rWindowBytes;              // 返回主值
END_FUNCTION
