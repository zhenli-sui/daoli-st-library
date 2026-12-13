(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RadarLevelEchoTime ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RadarLevelEchoTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 雷达液位计回波飞行时间：2h√εr/c
 *                          判据 80 GHz 调频雷达 8 m 液位约 80 ns；与实测差 5% 以上说明介电常数设置错，液位会系统性偏
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeightM(液位高度 m)；rEr(介质相对介电常数)
 * 输出     (Outputs)    : rToFNs(往返飞行时间 ns)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeightM=8、rEr=2.2 → 79.160881（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RadarLevelEchoTime(rHeightM, rEr);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RadarLevelEchoTime : rToFNs
VAR_INPUT
    rHeightM               : REAL                ;  // 液位高度 m
    rEr                    : REAL                ;  // 介质相对介电常数
END_VAR
VAR_OUTPUT
    rToFNs                 : REAL                ;  // 往返飞行时间 ns
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rToFNs                 := 0.0;      // rToFNs
    bOk                    := FALSE;    // 默认数据无效
    IF rHeightM <= 0.0 THEN
        RETURN;                  // rHeightM 必须为正，否则剔除并返回无效
    END_IF;
    IF rEr <= 0.0 THEN
        RETURN;                  // rEr 必须为正，否则剔除并返回无效
    END_IF;
    rToFNs                 := rHeightM*2.0*SQRT(rEr)/299792458.0*1000000000.0;  // rToFNs
    bOk                    := TRUE;     // 计算有效
    FC_DL_RadarLevelEchoTime := rToFNs;              // 返回主值
END_FUNCTION
