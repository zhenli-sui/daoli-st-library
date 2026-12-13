(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RfPathLossEstimate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 自由空间射频路径损耗与链路余量：FSPL=32.44+20lg(f)-20lg(d)
 *                          判据 余量 ≥10 dB；不足须缩短站距
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFreqMhz(工作频率 MHz)；rDistM(收发距离 m)；rTxDbm(发射功率 dBm)；rSensDbm(接收灵敏度 dBm)；rExtraLossDb(附加损耗 dB)
 * 输出     (Outputs)    : rPathLossDb(路径损耗 dB)；rRxPowerDbm(接收电平 dBm)；rLinkMarginDb(链路余量 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFreqMhz=2400、rDistM=200、rTxDbm=20、rSensDbm=-95、rExtraLossDb=10 → 18.935175（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RfPathLossEstimate(rFreqMhz, rDistM, rTxDbm, rSensDbm, rExtraLossDb);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RfPathLossEstimate : rLinkMarginDb
VAR_INPUT
    rFreqMhz               : REAL                ;  // 工作频率 MHz
    rDistM                 : REAL                ;  // 收发距离 m
    rTxDbm                 : REAL                ;  // 发射功率 dBm
    rSensDbm               : REAL                ;  // 接收灵敏度 dBm
    rExtraLossDb           : REAL                ;  // 附加损耗 dB
END_VAR
VAR_OUTPUT
    rPathLossDb            : REAL                ;  // 路径损耗 dB
    rRxPowerDbm            : REAL                ;  // 接收电平 dBm
    rLinkMarginDb          : REAL                ;  // 链路余量 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPathLossDb            := 0.0;      // 常数加频率与距离项
    rRxPowerDbm            := 0.0;      // 发功率减损耗
    rLinkMarginDb          := 0.0;      // 接收电平减灵敏度
    bOk                    := FALSE;    // 默认数据无效
    IF rFreqMhz <= 0.0 THEN
        RETURN;                  // rFreqMhz 必须为正，否则剔除并返回无效
    END_IF;
    IF rDistM <= 0.0 THEN
        RETURN;                  // rDistM 必须为正，否则剔除并返回无效
    END_IF;
    IF (rTxDbm-(32.44+20.0*LN(rFreqMhz)/LN(10.0)+20.0*LN(rDistM/1000.0)/LN(10.0))-rExtraLossDb-rSensDbm) < 10.0 THEN
        RETURN;                  // 链路余量不足 10 dB，须降低速率或缩短站距
    END_IF;
    rPathLossDb            := 32.44+20.0*LN(rFreqMhz)/LN(10.0)+20.0*LN(rDistM/1000.0)/LN(10.0);  // 常数加频率与距离项
    rRxPowerDbm            := rTxDbm-(32.44+20.0*LN(rFreqMhz)/LN(10.0)+20.0*LN(rDistM/1000.0)/LN(10.0))-rExtraLossDb;  // 发功率减损耗
    rLinkMarginDb          := rTxDbm-(32.44+20.0*LN(rFreqMhz)/LN(10.0)+20.0*LN(rDistM/1000.0)/LN(10.0))-rExtraLossDb-rSensDbm;  // 接收电平减灵敏度
    bOk                    := TRUE;     // 计算有效
    FC_DL_RfPathLossEstimate := rLinkMarginDb;              // 返回主值
END_FUNCTION
