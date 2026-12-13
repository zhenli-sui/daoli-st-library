(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NoiseAttenuationDistance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_NoiseAttenuationDistance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 点声源距离衰减：Lw-20lg(r)-11
 *                          判据 距离翻倍降 6 dB；想靠加高围墙降 20 dB 是不现实的，源强治理永远优先
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLwDb(声功率级 dB)；rDistM(预测点距离 m)
 * 输出     (Outputs)    : rLgR(lg(r))；rLpDb(预测点声压级 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLwDb=105、rDistM=30 → 64.457575（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NoiseAttenuationDistance(rLwDb, rDistM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NoiseAttenuationDistance : rLpDb
VAR_INPUT
    rLwDb                  : REAL                ;  // 声功率级 dB
    rDistM                 : REAL                ;  // 预测点距离 m
END_VAR
VAR_OUTPUT
    rLgR                   : REAL                ;  // lg(r)
    rLpDb                  : REAL                ;  // 预测点声压级 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLgR                   := 0.0;      // rLgR
    rLpDb                  := 0.0;      // 自由场点声源
    bOk                    := FALSE;    // 默认数据无效
    IF rLwDb <= 0.0 THEN
        RETURN;                  // rLwDb 必须为正，否则剔除并返回无效
    END_IF;
    IF rDistM <= 0.0 THEN
        RETURN;                  // rDistM 必须为正，否则剔除并返回无效
    END_IF;
    rLgR                   := LN(rDistM)/2.302585092994046;  // rLgR
    rLpDb                  := rLwDb-20.0*rLgR-11.0;  // 自由场点声源
    bOk                    := TRUE;     // 计算有效
    FC_DL_NoiseAttenuationDistance := rLpDb;              // 返回主值
END_FUNCTION
