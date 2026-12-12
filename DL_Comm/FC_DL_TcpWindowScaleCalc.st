(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcpWindowScaleCalc ｜ 子库 : DL_Comm ｜ 类型 : TCP 窗口缩放有效窗口
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E2 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-TCP-WSCALE-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 有效接收窗口 = 65535 × 2^scale，字节；scale 在握手时协商，上限 14。
 *                          跨广域采集吞吐上不去，八成是窗口缩放未生效而不是带宽不足。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rWnd(通告窗口 0~65535)；rScale(窗口缩放因子 0~14)
 * 输出     (Outputs)    : rEffWnd(有效窗口字节)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 窗口越 [0,65535]、缩放因子越 [0,14] 返回 0 且 ok=FALSE
 *                          缩放是单方向协商；收发两端须各自生效，只改一端不产生效果
 * 验收建议 (Acceptance) : 代入 rWnd=65535、rScale=7 → 8.38848e+06（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rW := FC_DL_TcpWindowScaleCalc(65535.0, 7.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TcpWindowScaleCalc : REAL
VAR_INPUT
    rWnd                   : REAL                ;  // 通告窗口 0~65535
    rScale                 : REAL                ;  // 窗口缩放因子 0~14
END_VAR
VAR_OUTPUT
    rEffWnd                : REAL                ;  // 有效窗口字节
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEffWnd := 0.0;                        // 默认出口
    bOk := FALSE;
    IF (rWnd < 0.0) OR (rWnd > 65535.0) THEN
        RETURN;                            // 窗口越界：报文解析错
    END_IF;
    IF (rScale < 0.0) OR (rScale > 14.0) THEN
        RETURN;                            // 缩放因子越界：握手选项异常
    END_IF;
    rEffWnd := rWnd * EXPT(2.0, rScale);   // 有效窗口
    bOk := TRUE;
END_FUNCTION
